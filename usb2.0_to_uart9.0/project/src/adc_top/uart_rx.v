module uart_rx #(parameter integer CLK_HZ=50000000, BAUD=115200)
(
    input  wire clk, 
    input wire rx, 
    output reg v=0, 
    output reg [7:0] d=8'h00
);

// 计算每个比特需要的时钟周期数
localparam integer CYCLES_PER_BIT = CLK_HZ / BAUD;

// 状态定义
localparam [1:0] IDLE  = 2'b00;  // 空闲状态，等待起始位
localparam [1:0] START = 2'b01;  // 起始位状态
localparam [1:0] DATA  = 2'b10;  // 数据位接收状态
localparam [1:0] STOP  = 2'b11;  // 停止位状态

// 状态寄存器
reg [1:0] state = IDLE;

// 时钟周期计数器（用于比特采样定时）
reg [$clog2(CYCLES_PER_BIT)-1:0] clk_cnt = 0;

// 数据位计数器（0-7）
reg [2:0] bit_cnt = 0;

// rx信号两级同步，防止亚稳态
reg rx_sync1 = 1'b1;
reg rx_sync2 = 1'b1;

always @(posedge clk) begin
    rx_sync1 <= rx;
    rx_sync2 <= rx_sync1;
end

// 主状态机
always @(posedge clk) begin
    case (state)
        IDLE: begin
            v <= 1'b0;
            clk_cnt <= 0;
            bit_cnt <= 0;
            
            // 检测起始位（rx下降沿，从1变0）
            if (rx_sync2 == 1'b0) begin
                state <= START;
            end
        end
        
        START: begin
            v <= 1'b0;
            
            // 等待半个比特时间，到达起始位中心位置
            if (clk_cnt == CYCLES_PER_BIT/2 - 1) begin
                // 再次确认是否为有效起始位
                if (rx_sync2 == 1'b0) begin
                    clk_cnt <= 0;
                    state <= DATA;
                end else begin
                    // 假起始位，返回空闲
                    state <= IDLE;
                end
            end else begin
                clk_cnt <= clk_cnt + 1;
            end
        end
        
        DATA: begin
            v <= 1'b0;
            
            // 等待一个完整的比特时间
            if (clk_cnt == CYCLES_PER_BIT - 1) begin
                clk_cnt <= 0;
                
                // 在比特中心位置采样数据（LSB先接收）
                d[bit_cnt] <= rx_sync2;
                
                if (bit_cnt == 7) begin
                    // 接收完8位数据
                    bit_cnt <= 0;
                    state <= STOP;
                end else begin
                    bit_cnt <= bit_cnt + 1;
                end
            end else begin
                clk_cnt <= clk_cnt + 1;
            end
        end
        
        STOP: begin
            // 等待一个完整的比特时间
            if (clk_cnt == CYCLES_PER_BIT - 1) begin
                clk_cnt <= 0;
                
                // 检查停止位是否为高电平
                if (rx_sync2 == 1'b1) begin
                    // 数据接收成功，产生一个时钟周期的有效信号
                    v <= 1'b1;
                end
                
                state <= IDLE;
            end else begin
                clk_cnt <= clk_cnt + 1;
                v <= 1'b0;
            end
        end
        
        default: begin
            state <= IDLE;
        end
    endcase
end

endmodule