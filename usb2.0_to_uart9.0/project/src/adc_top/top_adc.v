module top_adc #(
  parameter integer CLK_HZ = 50_000_000,  // 时钟频率60MHz
  parameter integer BAUD   = 115200       // UART波特率
)(
  input  wire        clk_in,      // 60 MHz system clock
  output wire        dco,         // ADC data clock
  input  wire [11:0] adc_d,       // ADC data (12-bit)
  input  wire        uart_rx_i,   // UART RX from host
  output wire        uart_tx,     // UART TX to host
  output wire        led,         // heartbeat LED
  input  wire        fifo_we_ctrl // FIFO写使能控制信号
);

  ////////////////////////////////
  // ADC时钟输出
  ////////////////////////////////
  assign dco = clk_in;
  
  ////////////////////////////////
  // 心跳LED ~1Hz
  ////////////////////////////////
  reg [25:0] hb = 0; 
  reg led_q = 1'b0;
  
  always @(posedge clk_in) begin
    if (hb == CLK_HZ-1) begin 
      hb    <= 0; 
      led_q <= ~led_q; 
    end else 
      hb <= hb + 1;
  end
  
  assign led = led_q;

  ////////////////////////////////
  // ADC数据采集模块
  ////////////////////////////////
  wire [15:0] wq;
  wire        we;
  
  ad9226_capture CAP (
    .dco(dco), 
    .din(adc_d), 
    .wdata(wq), 
    .we(we)
  );

  ////////////////////////////////
  // 异步FIFO (dco -> clk_in)
  ////////////////////////////////
  wire        empty;
  wire [15:0] rq;
  reg         rd   = 1'b0;
  reg         rd_d = 1'b0;

 /* async_fifo #(
    .W(16), 
    .A(12)
  ) F0 (
    .wr_clk(dco),
    .rd_clk(clk_in),
    .rst(1'b0),
    .wr_en(fifo_we_ctrl),
    .din(wq),
    .full(),          // unused
    .rd_en(rd),
    .dout(rq),
    .empty(empty)
  );
*/
fifo_top your_instance_name(
		.Data(wq), //input [15:0] Data
		.Reset(0), //input Reset
		.WrClk(dco), //input WrClk
		.RdClk(clk_in), //input RdClk
		.WrEn(1), //input WrEn
		.RdEn(rd), //input RdEn
		.AlmostEmptyTh(), //input [11:0] AlmostEmptyTh
		.Wnum(), //output [12:0] Wnum
		.Rnum(), //output [12:0] Rnum
		.Almost_Empty(), //output Almost_Empty
		.Almost_Full(), //output Almost_Full
		.Q(rq), //output [15:0] Q
		.Empty(empty), //output Empty
		.Full() //output Full
	);

  ////////////////////////////////
  // UART发送模块
  ////////////////////////////////
  wire       tx_busy;
  reg        tx_wr = 1'b0;
  reg [7:0]  tx_d  = 8'h00;
  
  uart_tx #(
    .CLK_HZ(CLK_HZ), 
    .BAUD(BAUD)
  ) TX (
    .clk(clk_in), 
    .wr(tx_wr), 
    .din(tx_d), 
    .busy(tx_busy), 
    .tx(uart_tx)
  );

  ////////////////////////////////
  // UART接收模块
  ////////////////////////////////
  wire       rx_v;
  wire [7:0] rx_d;
  
  uart_rx #(
    .CLK_HZ(CLK_HZ), 
    .BAUD(BAUD)
  ) RX (
    .clk(clk_in), 
    .rx(uart_rx_i), 
    .v(rx_v), 
    .d(rx_d)
  );

  ////////////////////////////////
  // 命令处理与数据传输控制
  ////////////////////////////////
  
  // 命令: 'A' + N => 传输 N*256 个样本 (小端序)
  reg        armed  = 1'b0;  // 命令准备标志
  reg [15:0] tosend = 16'd0; // 待发送样本计数器

  // 数据流水线寄存器
  reg        have  = 1'b0;   // 标志：samp中有有效的16位样本
  reg        half  = 1'b0;   // 标志：0=发送低字节, 1=发送高字节
  reg [15:0] samp  = 16'd0;  // 16位样本缓存
  
  // ✅ 修复：新增发送状态锁，防止连续触发
  reg        tx_pending = 1'b0;

  always @(posedge clk_in) begin
    // 默认清除单周期脉冲信号
    tx_wr <= 1'b0;
    rd    <= 1'b0;

    ////////////////////////////////
    // 命令处理逻辑
    ////////////////////////////////
    if (rx_v) begin
      if (!armed && rx_d == "A") begin
        // 收到'A'命令，进入armed状态
        armed <= 1'b1;
      end
      else if (armed) begin
        // 收到N字节，设置传输数量为N*256
        tosend <= {rx_d, 8'h00};
        armed  <= 1'b0;
      end
    end

    ////////////////////////////////
    // FIFO读取逻辑
    ////////////////////////////////
    // 条件：需要发送数据 且 缓存为空
    if (tosend != 0 && !have) begin
      // FIFO非空则发起读请求
      if (!empty) 
        rd <= 1'b1;
      
      // rd延迟一拍后锁存数据
      if (rd_d) begin
        samp <= rq;
        have <= 1'b0;  // 先清零，下面会置1
      end
    end

    // rd延迟一个周期以匹配FIFO输出延迟
    rd_d <= rd;
    
    // rd_d有效时，标记数据已就绪
    if (rd_d) 
      have <= 1'b1;

    ////////////////////////////////
    // UART发送逻辑 (小端序)
    ////////////////////////////////
    // ✅ 修复：添加 !tx_pending 条件防止竞争
    // 条件：有数据要发送 且 有有效样本 且 UART空闲 且 无挂起请求
    if (tosend != 0 && have && !tx_busy && !tx_pending) begin
      // 根据half标志选择发送高字节或低字节
      tx_d  <= (half ? samp[15:8] : samp[7:0]);
      tx_wr <= 1'b1;
      
      // ✅ 设置发送挂起标志，防止下个周期再次触发
      tx_pending <= 1'b1;
      
      if (half) begin
        // 已发送高字节，完成一个样本的传输
        half   <= 1'b0;      // 重置为发送低字节
        have   <= 1'b0;      // 清空样本缓存标志
        tosend <= tosend - 1; // 样本计数减1
      end 
      else begin
        // 已发送低字节，下次发送高字节
        half <= 1'b1;
      end
    end
    
    ////////////////////////////////
    // ✅ 修复：释放发送状态锁
    ////////////////////////////////
    // 当UART确实变忙后，释放挂起标志
    // 这确保了在UART启动和下次发送之间有明确的间隔
    if (tx_pending && tx_busy) begin
      tx_pending <= 1'b0;
    end
  end

endmodule

/*******************************************************************************
 * 修复说明：
 * 
 * 问题：原代码中，当发送低字节后half立即变为1，如果此时tx_busy还未置1，
 *       会在下一个周期再次满足发送条件，导致高字节的发送请求覆盖低字节。
 * 
 * 解决方案：
 * 1. 新增 tx_pending 标志作为发送状态锁
 * 2. 发送请求时设置 tx_pending = 1，阻止连续触发
 * 3. 等待 tx_busy = 1 确认UART启动后，清除 tx_pending
 * 4. 这确保了两次发送之间有明确的握手和间隔
 * 
 * 时序改进：
 * 原设计：
 *   T1: 发送低字节，half→1
 *   T2: ❌立即再次触发，发送高字节（可能覆盖）
 * 
 * 修复后：
 *   T1: 发送低字节，half→1，tx_pending→1
 *   T2: ✅被tx_pending阻止
 *   T3: tx_busy→1，tx_pending→0
 *   T4-TN: UART发送中
 *   TN+1: tx_busy→0，✅正常发送高字节
 * 
 ******************************************************************************/