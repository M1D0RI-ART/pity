module hdmi_color #(
  parameter integer CLK_HZ = 50_000_000,     // 系统时钟频率50MHz
  parameter integer SAMPLE_DIV = 1           // 采样分频系数（4=速度降为1/4）
)(
  input  wire        clk_in,              // 50MHz系统时钟输入
  output wire        dco,                 // FPGA输出给ADC的采样时钟
  input  wire [11:0] adc_d,               // 12位ADC数据输入
  // HDMI输出接口
  output wire        tmds_clk_p,
  output wire        tmds_clk_n,
  output wire [2:0]  tmds_data_p,
  output wire [2:0]  tmds_data_n,
  // 状态指示LED（PLL锁定+1Hz心跳）
  output wire        led
);

// -------------------------- 1. ADC采样时钟生成（修改：添加分频器） --------------------------
reg [$clog2(SAMPLE_DIV)-1:0] sample_div_cnt = 0;
reg dco_reg = 1'b0;

always @(posedge clk_in) begin
    if (sample_div_cnt == SAMPLE_DIV - 1) begin
        sample_div_cnt <= 0;
        dco_reg <= ~dco_reg;  // 翻转时钟
    end else begin
        sample_div_cnt <= sample_div_cnt + 1;
    end
end

assign dco = dco_reg;  // 分频后的采样时钟（50MHz / SAMPLE_DIV / 2）

// -------------------------- 2. ADC数据采集模块 --------------------------
wire [15:0] adc_wdata;  // 12位→16位扩展后的数据
wire adc_we;            // 数据有效写使能

ad9226_capture_2 adc_capture_2_2inst(
    .dco(dco),
    .din(adc_d),
    .wdata(adc_wdata),
    .we(adc_we)
);

// -------------------------- 3. 异步FIFO（跨时钟域缓存） --------------------------
wire fifo_full;         // FIFO满标志
wire fifo_empty;        // FIFO空标志
wire [15:0] fifo_rdata; // FIFO读出的数据
wire fifo_rd_en;        // FIFO读使能（由wave_generator驱动，声明为wire）

async_fifo_2 #(
    .W(16),  // 数据位宽
    .A(12)   // 地址位宽→深度=4096
) adc_fifo_inst(
    // 写端口（ADC侧）
    .wr_clk(dco),
    .rd_clk(clk_vga),
    .rst(1'b0),
    .wr_en(adc_we & ~fifo_full),
    .din(adc_wdata),
    .full(fifo_full),
    // 读端口（HDMI侧）
    .rd_en(fifo_rd_en),
    .dout(fifo_rdata),
    .empty(fifo_empty)
);

// -------------------------- 4. PLL模块（生成HDMI所需时钟） --------------------------
wire clk_vga;         // 33MHz像素时钟
wire clk_vgax5;       // 165MHz 5倍像素时钟
wire pll_lock;        // PLL锁定信号

Gowin_PLL_1 Gowin_PLL_inst(
    .lock(pll_lock),
    .clkout0(clk_vga),
    .clkout1(clk_vgax5),
    .clkin(clk_in)
);

// -------------------------- 5. HDMI显示时序驱动 --------------------------
wire disp_data_req;      // 有效显示区域请求
wire [11:0] disp_h_addr; // 水平地址（0~799）
wire [11:0] disp_v_addr; // 垂直地址（0~479）
wire video_hs;           // 行同步信号
wire video_vs;           // 场同步信号
wire video_de;           // 显示使能信号
wire [7:0] video_r;      // 红色通道
wire [7:0] video_g;      // 绿色通道
wire [7:0] video_b;      // 蓝色通道

// 适配你提供的disp_driver.v（依赖disp_parameter_cfg.v）
disp_driver disp_driver_inst(
    .ClkDisp(clk_vga),
    .Rst_n(1'b1),
    .Data(disp_data),
    .DataReq(disp_data_req),
    .H_Addr(disp_h_addr),
    .V_Addr(disp_v_addr),
    .Disp_HS(video_hs),
    .Disp_VS(video_vs),
    .Disp_Red(video_r),
    .Disp_Green(video_g),
    .Disp_Blue(video_b),
    .Disp_DE(video_de),
    .Disp_PCLK()
);

// -------------------------- 6. 波形生成模块（修改：GAIN=8降低幅值） --------------------------
wire [23:0] disp_data;

wave_generator #(
    .DISP_WIDTH(800),
    .DISP_HEIGHT(480),
    .ADC_BIT(16),
    .DC_OFFSET(2048),    // ADC扩展后实际范围是0-4095
    .GAIN(6)             // 修改：从16降为8，幅值减半
) wave_generator_inst(
    .clk(clk_vga),
    .rst_n(pll_lock),
    .fifo_rdata(fifo_rdata),
    .fifo_rd_en(fifo_rd_en),
    .fifo_empty(fifo_empty),
    .disp_h_addr(disp_h_addr),
    .disp_v_addr(disp_v_addr),
    .disp_data_req(disp_data_req),
    .disp_data(disp_data)
);

// -------------------------- 7. HDMI DVI编码 --------------------------
dvi_encoder dvi_encoder_inst(
    .pixelclk(clk_vga),
    .pixelclk5x(clk_vgax5),
    .rst_n(pll_lock),
    .blue_din(video_b),
    .green_din(video_g),
    .red_din(video_r),
    .hsync(video_hs),
    .vsync(video_vs),
    .de(video_de),
    .tmds_clk_p(tmds_clk_p),
    .tmds_clk_n(tmds_clk_n),
    .tmds_data_p(tmds_data_p),
    .tmds_data_n(tmds_data_n)
);

// -------------------------- 8. 状态LED --------------------------
reg [25:0] hb_cnt = 26'd0;
reg led_q = 1'b0;

always @(posedge clk_in) begin
    if (hb_cnt == CLK_HZ - 1) begin
        hb_cnt <= 26'd0;
        led_q <= ~led_q;
    end else begin
        hb_cnt <= hb_cnt + 26'd1;
    end
end

assign led = led_q & pll_lock;

endmodule