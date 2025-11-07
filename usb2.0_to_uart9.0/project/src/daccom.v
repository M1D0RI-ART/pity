module daccom 
#(
    parameter CLK_FREQ = 30'd60000000  // 系统时钟频率 60MHz
)
(
    input              CLK,            // 系统时钟
    input              RST,            // 复位信号，高电平有效
    
    // 与selector的接口信号
    input   [15:0]     TX_DATA,        // 来自selector的16位数据（高8位为0，低8位有效）
    input              TX_DATA_VAL,    // 数据有效信号，高电平表示TX_DATA有效
    output reg         TX_BUSY,        // 忙信号，高电平表示模块正忙，不能接收新数据
    
    // 48位数据输出接口
    output reg [47:0]  TRANS_DATA,     // 48位输出数据
    output reg         TRANS_DATA_VAL  // 数据输出有效信号，组成48位后置高一个周期
);

    // 状态定义
    localparam IDLE       = 2'b00;  // 空闲状态
    localparam RECEIVE    = 2'b01;  // 接收数据状态
    localparam WAIT_500   = 2'b10;  // 等待500个时钟周期
    localparam OUTPUT     = 2'b11;  // 输出状态
    
    // 内部寄存器
    reg [1:0]   state;              // 当前状态
    reg [9:0]   wait_cnt;           // 等待计数器
    reg [2:0]   byte_cnt;           // 字节计数器（0-5）
    reg [7:0]   byte_buf_0;         // 第1个字节缓冲区
    reg [7:0]   byte_buf_1;         // 第2个字节缓冲区
    reg [7:0]   byte_buf_2;         // 第3个字节缓冲区
    reg [7:0]   byte_buf_3;         // 第4个字节缓冲区
    reg [7:0]   byte_buf_4;         // 第5个字节缓冲区
    reg [7:0]   byte_buf_5;         // 第6个字节缓冲区
    
    // 主状态机 - 纯时序逻辑
    always @(posedge CLK or posedge RST) begin
        if (RST) begin
            // 复位所有寄存器
            state <= IDLE;
            wait_cnt <= 10'd0;
            byte_cnt <= 3'd0;
            byte_buf_0 <= 8'd0;
            byte_buf_1 <= 8'd0;
            byte_buf_2 <= 8'd0;
            byte_buf_3 <= 8'd0;
            byte_buf_4 <= 8'd0;
            byte_buf_5 <= 8'd0;
            TX_BUSY <= 1'b0;
            TRANS_DATA <= 48'd0;
            TRANS_DATA_VAL <= 1'b0;
        end
        else begin
            // 默认值
            TRANS_DATA_VAL <= 1'b0;
            
            case (state)
                IDLE: begin
                    TX_BUSY <= 1'b0;
                    wait_cnt <= 10'd0;
                    
                    if (TX_DATA_VAL) begin
                        // 接收数据并存储到对应缓冲区
                        case (byte_cnt)
                            3'd0: byte_buf_0 <= TX_DATA[7:0];
                            3'd1: byte_buf_1 <= TX_DATA[7:0];
                            3'd2: byte_buf_2 <= TX_DATA[7:0];
                            3'd3: byte_buf_3 <= TX_DATA[7:0];
                            3'd4: byte_buf_4 <= TX_DATA[7:0];
                            3'd5: byte_buf_5 <= TX_DATA[7:0];
                        endcase
                        
                        // 进入接收状态
                        state <= RECEIVE;
                        TX_BUSY <= 1'b1;
                    end
                end
                
                RECEIVE: begin
                    // 立即进入等待状态
                    state <= WAIT_500;
                    TX_BUSY <= 1'b1;
                end
                
                WAIT_500: begin
                    if (wait_cnt < 10'd499) begin
                        // 继续等待
                        wait_cnt <= wait_cnt + 10'd1;
                        TX_BUSY <= 1'b1;
                    end
                    else begin
                        // 等待完成
                        wait_cnt <= 10'd0;
                        
                        if (byte_cnt == 3'd5) begin
                            // 已接收6个字节，准备输出
                            state <= OUTPUT;
                            TX_BUSY <= 1'b1;
                        end
                        else begin
                            // 继续接收下一个字节
                            byte_cnt <= byte_cnt + 3'd1;
                            state <= IDLE;
                            TX_BUSY <= 1'b0;
                        end
                    end
                end
                
                OUTPUT: begin
                    // 输出48位数据
                    TRANS_DATA <= {byte_buf_5, byte_buf_4, byte_buf_3, byte_buf_2, byte_buf_1, byte_buf_0};
                    TRANS_DATA_VAL <= 1'b1;
                    
                    // 重置字节计数器
                    byte_cnt <= 3'd0;
                    
                    // 返回空闲状态
                    state <= IDLE;
                    TX_BUSY <= 1'b0;
                end
                
                default: begin
                    state <= IDLE;
                    TX_BUSY <= 1'b0;
                end
            endcase
        end
    end

endmodule