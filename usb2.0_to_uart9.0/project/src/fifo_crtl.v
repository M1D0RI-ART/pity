// FIFO控制模块
// 功能：检测UART3数据从其他值变为0x08，或在0x08和0x09之间切换时，
//       触发FIFO写入4096个数据，写满后停止，直到下次触发
module fifo_crtl(
    input  wire        clk,              // 系统时钟
    input  wire        rst_n,            // 复位信号（低有效）
    input  wire [7:0]  uart_data,        // UART3并行输出数据
    input  wire        uart_rx_done,     // UART3接收完成标志
    input  wire        adc_we_orig,      // ADC原始写使能信号
    output reg         fifo_we           // FIFO写使能输出
);

    // 参数定义
    localparam FIFO_DEPTH = 13'd6000;    // FIFO深度为4096    多写一点怕写不满
    
    // 内部寄存器
    reg [7:0]  uart_data_prev;           // 保存上一次的UART数据
    reg [11:0] write_counter;            // 写入计数器（0-4095）
    reg        capture_enable;           // 采集使能标志
    reg        uart_rx_done_d1;          // uart_rx_done延迟一拍，用于边沿检测
    
    // 检测uart_rx_done的上升沿
    wire uart_rx_done_posedge;
    assign uart_rx_done_posedge = uart_rx_done && !uart_rx_done_d1;
    
    // 检测触发条件：
    // 1. 从非0x08/0x09变为0x08
    // 2. 0x08变为0x09
    // 3. 0x09变为0x08
    wire trigger_condition;
    assign trigger_condition = uart_rx_done_posedge && 
                               (
                                 // 条件1：从其他值变为0x08
                                 ((uart_data_prev != 8'h08) && (uart_data_prev != 8'h09) && (uart_data == 8'h08)) ||
                                 // 条件2：0x08 ↔ 0x09 切换
                                 ((uart_data_prev == 8'h08) && (uart_data == 8'h09)) ||
                                 ((uart_data_prev == 8'h09) && (uart_data == 8'h08))
                               );
    
    // 主逻辑
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            uart_data_prev    <= 8'h00;
            write_counter     <= 12'd0;
            capture_enable    <= 1'b0;
            uart_rx_done_d1   <= 1'b0;
        end
        else begin
            // 延迟uart_rx_done用于边沿检测
            uart_rx_done_d1 <= uart_rx_done;
            
            // 在uart_rx_done上升沿时保存当前数据
            if (uart_rx_done_posedge) begin
                uart_data_prev <= uart_data;
            end
            
            // 检测触发条件
            if (trigger_condition) begin
                // 触发新的采集周期
                capture_enable <= 1'b1;
                write_counter  <= 12'd0;
            end
            // 采集过程中，当ADC写使能有效时计数
            else if (capture_enable && adc_we_orig) begin
                if (write_counter < FIFO_DEPTH - 1) begin
                    write_counter <= write_counter + 1'b1;
                end
                else begin
                    // 写满4096个数据，停止采集
                    capture_enable <= 1'b0;
                    write_counter  <= 12'd0;
                end
            end
        end
    end
    
    // FIFO写使能输出逻辑
    // 只有在采集使能且写入未满时才允许写入
    always @(*) begin
        if (capture_enable && (write_counter < FIFO_DEPTH)) begin
            fifo_we = adc_we_orig;
        end
        else begin
            fifo_we = 1'b0;
        end
    end

endmodule