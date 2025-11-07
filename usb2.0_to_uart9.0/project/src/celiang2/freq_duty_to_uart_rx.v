//============================================================================
// 模块名称: freq_duty_to_uart_rx (优化版 - 传输原始计数器值)
// 功能描述: 将计数器原始数据转换为串行UART格式
//          - 传输fs_cnt, fx_cnt, high_cnt三个32位计数器值
//          - 保持握手机制和data_valid同步
//          - 上位机负责频率和占空比的计算
//============================================================================

module freq_duty_to_uart_rx #(
    parameter CLK_FREQ = 60_000_000,        
    parameter BAUD_RATE = 115200,           
    parameter SEND_INTERVAL = 60_000_000    
)(
    input              clk,                 
    input              rst,                 
    
    // 来自频率测量模块的计数器数据
    input  [31:0]      fs_cnt,              // 基准时钟计数
    input  [31:0]      fx_cnt,              // 被测信号计数
    input  [31:0]      high_cnt,            // 高电平计数
    input              data_valid,          // 数据有效信号
    
    // UART RXD输出
    output reg         uart_rxd_out         
);

//==============================================================
// 参数定义
//==============================================================
localparam FRAME_HEAD_H   = 8'hAA;
localparam FRAME_HEAD_L   = 8'h55;
localparam FRAME_TAIL_H   = 8'h0D;
localparam FRAME_TAIL_L   = 8'h0A;

localparam BIT_PERIOD = CLK_FREQ / BAUD_RATE;

// 状态机定义 - 修改为传输3个32位值
localparam IDLE           = 5'd0;
localparam WAIT_SEND      = 5'd1;
localparam SEND_HEAD_H    = 5'd2;
localparam SEND_HEAD_L    = 5'd3;
// fs_cnt (4字节)
localparam SEND_FS_0      = 5'd4;
localparam SEND_FS_1      = 5'd5;
localparam SEND_FS_2      = 5'd6;
localparam SEND_FS_3      = 5'd7;
// fx_cnt (4字节)
localparam SEND_FX_0      = 5'd8;
localparam SEND_FX_1      = 5'd9;
localparam SEND_FX_2      = 5'd10;
localparam SEND_FX_3      = 5'd11;
// high_cnt (4字节)
localparam SEND_HIGH_0    = 5'd12;
localparam SEND_HIGH_1    = 5'd13;
localparam SEND_HIGH_2    = 5'd14;
localparam SEND_HIGH_3    = 5'd15;
// 帧尾
localparam SEND_TAIL_H    = 5'd16;
localparam SEND_TAIL_L    = 5'd17;
localparam WAIT_COMPLETE  = 5'd18;

//==============================================================
// 内部信号
//==============================================================
reg [4:0]  state;
reg [4:0]  next_state;
reg [31:0] send_timer;
reg [31:0] fs_cnt_latch;
reg [31:0] fx_cnt_latch;
reg [31:0] high_cnt_latch;
reg        send_start;

// 数据有效信号的跨时钟域同步
reg        data_valid_d0;
reg        data_valid_d1;
reg        data_valid_d2;
wire       data_valid_sync;
wire       data_valid_posedge;

// UART发送相关
reg [7:0]  tx_byte;
reg        tx_start;
reg        tx_busy;
reg [3:0]  bit_index;
reg [15:0] bit_timer;
reg [7:0]  tx_shift_reg;

//==============================================================
// 数据有效信号跨时钟域同步（三级同步）
//==============================================================
always @(posedge clk or posedge rst) begin
    if (rst) begin
        data_valid_d0 <= 1'b0;
        data_valid_d1 <= 1'b0;
        data_valid_d2 <= 1'b0;
    end
    else begin
        data_valid_d0 <= data_valid;
        data_valid_d1 <= data_valid_d0;
        data_valid_d2 <= data_valid_d1;
    end
end

assign data_valid_sync = data_valid_d1;
assign data_valid_posedge = data_valid_d1 & ~data_valid_d2;

//==============================================================
// 发送间隔定时器（可选：使用定时器或data_valid触发）
//==============================================================
always @(posedge clk or posedge rst) begin
    if (rst) begin
        send_timer <= 32'd0;
        send_start <= 1'b0;
    end
    else begin
        // 方式1：使用data_valid触发（推荐）
        if (data_valid_posedge && state == IDLE) begin
            send_start <= 1'b1;
            send_timer <= 32'd0;
        end
        // 方式2：使用定时器触发（备选）
        else if (send_timer >= SEND_INTERVAL - 1 && state == IDLE) begin
            send_timer <= 32'd0;
            send_start <= 1'b1;
        end
        else begin
            if (state == IDLE)
                send_timer <= send_timer + 1'b1;
            send_start <= 1'b0;
        end
    end
end

//==============================================================
// 锁存输入数据 - 在data_valid信号时锁存
//==============================================================
always @(posedge clk or posedge rst) begin
    if (rst) begin
        fs_cnt_latch   <= 32'd0;
        fx_cnt_latch   <= 32'd0;
        high_cnt_latch <= 32'd0;
    end
    else if (data_valid_posedge) begin
        fs_cnt_latch   <= fs_cnt;
        fx_cnt_latch   <= fx_cnt;
        high_cnt_latch <= high_cnt;
    end
end

//==============================================================
// 状态机 - 字节发送控制
//==============================================================
always @(posedge clk or posedge rst) begin
    if (rst) begin
        state <= IDLE;
    end
    else begin
        state <= next_state;
    end
end

//==============================================================
// 状态机组合逻辑
//==============================================================
always @(*) begin
    next_state = state;
    tx_byte = 8'h00;
    tx_start = 1'b0;
    
    case (state)
        IDLE: begin
            if (send_start) begin
                next_state = WAIT_SEND;
            end
        end
        
        WAIT_SEND: begin
            if (!tx_busy) begin
                next_state = SEND_HEAD_H;
            end
        end
        
        // 帧头
        SEND_HEAD_H: begin
            tx_byte = FRAME_HEAD_H;
            if (!tx_busy) begin
                tx_start = 1'b1;
                next_state = SEND_HEAD_L;
            end
        end
        
        SEND_HEAD_L: begin
            tx_byte = FRAME_HEAD_L;
            if (!tx_busy) begin
                tx_start = 1'b1;
                next_state = SEND_FS_0;
            end
        end
        
        // fs_cnt (小端序)
        SEND_FS_0: begin
            tx_byte = fs_cnt_latch[7:0];
            if (!tx_busy) begin
                tx_start = 1'b1;
                next_state = SEND_FS_1;
            end
        end
        
        SEND_FS_1: begin
            tx_byte = fs_cnt_latch[15:8];
            if (!tx_busy) begin
                tx_start = 1'b1;
                next_state = SEND_FS_2;
            end
        end
        
        SEND_FS_2: begin
            tx_byte = fs_cnt_latch[23:16];
            if (!tx_busy) begin
                tx_start = 1'b1;
                next_state = SEND_FS_3;
            end
        end
        
        SEND_FS_3: begin
            tx_byte = fs_cnt_latch[31:24];
            if (!tx_busy) begin
                tx_start = 1'b1;
                next_state = SEND_FX_0;
            end
        end
        
        // fx_cnt (小端序)
        SEND_FX_0: begin
            tx_byte = fx_cnt_latch[7:0];
            if (!tx_busy) begin
                tx_start = 1'b1;
                next_state = SEND_FX_1;
            end
        end
        
        SEND_FX_1: begin
            tx_byte = fx_cnt_latch[15:8];
            if (!tx_busy) begin
                tx_start = 1'b1;
                next_state = SEND_FX_2;
            end
        end
        
        SEND_FX_2: begin
            tx_byte = fx_cnt_latch[23:16];
            if (!tx_busy) begin
                tx_start = 1'b1;
                next_state = SEND_FX_3;
            end
        end
        
        SEND_FX_3: begin
            tx_byte = fx_cnt_latch[31:24];
            if (!tx_busy) begin
                tx_start = 1'b1;
                next_state = SEND_HIGH_0;
            end
        end
        
        // high_cnt (小端序)
        SEND_HIGH_0: begin
            tx_byte = high_cnt_latch[7:0];
            if (!tx_busy) begin
                tx_start = 1'b1;
                next_state = SEND_HIGH_1;
            end
        end
        
        SEND_HIGH_1: begin
            tx_byte = high_cnt_latch[15:8];
            if (!tx_busy) begin
                tx_start = 1'b1;
                next_state = SEND_HIGH_2;
            end
        end
        
        SEND_HIGH_2: begin
            tx_byte = high_cnt_latch[23:16];
            if (!tx_busy) begin
                tx_start = 1'b1;
                next_state = SEND_HIGH_3;
            end
        end
        
        SEND_HIGH_3: begin
            tx_byte = high_cnt_latch[31:24];
            if (!tx_busy) begin
                tx_start = 1'b1;
                next_state = SEND_TAIL_H;
            end
        end
        
        // 帧尾
        SEND_TAIL_H: begin
            tx_byte = FRAME_TAIL_H;
            if (!tx_busy) begin
                tx_start = 1'b1;
                next_state = SEND_TAIL_L;
            end
        end
        
        SEND_TAIL_L: begin
            tx_byte = FRAME_TAIL_L;
            if (!tx_busy) begin
                tx_start = 1'b1;
                next_state = WAIT_COMPLETE;
            end
        end
        
        WAIT_COMPLETE: begin
            if (!tx_busy) begin
                next_state = IDLE;
            end
        end
        
        default: begin
            next_state = IDLE;
        end
    endcase
end

//==============================================================
// UART串行发送器
//==============================================================
always @(posedge clk or posedge rst) begin
    if (rst) begin
        uart_rxd_out <= 1'b1;
        tx_busy <= 1'b0;
        bit_index <= 4'd0;
        bit_timer <= 16'd0;
        tx_shift_reg <= 8'd0;
    end
    else begin
        if (!tx_busy) begin
            uart_rxd_out <= 1'b1;
            if (tx_start) begin
                tx_busy <= 1'b1;
                tx_shift_reg <= tx_byte;
                bit_index <= 4'd0;
                bit_timer <= 16'd0;
                uart_rxd_out <= 1'b0;  // 起始位
            end
        end
        else begin
            if (bit_timer >= BIT_PERIOD - 1) begin
                bit_timer <= 16'd0;
                
                if (bit_index < 4'd9) begin
                    bit_index <= bit_index + 1'b1;
                    
                    if (bit_index == 4'd0) begin
                        uart_rxd_out <= tx_shift_reg[0];
                        tx_shift_reg <= {1'b0, tx_shift_reg[7:1]};
                    end
                    else if (bit_index < 4'd8) begin
                        uart_rxd_out <= tx_shift_reg[0];
                        tx_shift_reg <= {1'b0, tx_shift_reg[7:1]};
                    end
                    else begin
                        uart_rxd_out <= 1'b1;  // 停止位
                    end
                end
                else begin
                    tx_busy <= 1'b0;
                    uart_rxd_out <= 1'b1;
                end
            end
            else begin
                bit_timer <= bit_timer + 1'b1;
            end
        end
    end
end

endmodule