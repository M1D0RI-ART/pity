//==============================================================
// I2C Master Module
// 功能: 接收16位数据，提取低8位，按I2C协议发送
// 作者: Generated for USB to I2C converter
// 日期: 2025
//==============================================================

module I2C_MASTER #(
    parameter CLK_FREQ = 60000000,    // 系统时钟频率 60MHz
    parameter I2C_FREQ = 100000       // I2C时钟频率 100kHz
)(
    input              CLK,           // 系统时钟
    input              RST,           // 复位信号
    
    // 与selector的接口信号
    input  [15:0]      TX_DATA,       // 接收的16位数据
    input              TX_DATA_VAL,   // 数据有效信号
    output reg         TX_BUSY,       // 忙信号
    
    // I2C物理接口
    output reg         SCL,           // I2C时钟线
    inout              SDA            // I2C数据线
);

    //==============================================================
    // 参数定义
    //==============================================================
    localparam IDLE       = 4'd0;
    localparam START      = 4'd1;
    localparam BIT7       = 4'd2;
    localparam BIT6       = 4'd3;
    localparam BIT5       = 4'd4;
    localparam BIT4       = 4'd5;
    localparam BIT3       = 4'd6;
    localparam BIT2       = 4'd7;
    localparam BIT1       = 4'd8;
    localparam BIT0       = 4'd9;
    localparam STOP       = 4'd10;
    
    // I2C时钟分频
    localparam I2C_DIV = CLK_FREQ / (I2C_FREQ * 4); // 4个相位
    
    //==============================================================
    // 内部信号
    //==============================================================
    reg [3:0]  state;
    reg [3:0]  next_state;
    reg [7:0]  tx_data_reg;        // 保存要发送的8位数据
    reg [15:0] clk_cnt;            // 时钟分频计数器
    reg [1:0]  phase;              // I2C时钟相位 0-3
    reg        sda_out;            // SDA输出数据
    reg        sda_oe;             // SDA输出使能
    
    //==============================================================
    // SDA三态控制
    //==============================================================
    assign SDA = sda_oe ? sda_out : 1'bz;
    
    //==============================================================
    // I2C时钟分频
    //==============================================================
    always @(posedge CLK or posedge RST) begin
        if (RST) begin
            clk_cnt <= 16'd0;
            phase <= 2'd0;
        end
        else if (state == IDLE) begin
            clk_cnt <= 16'd0;
            phase <= 2'd0;
        end
        else if (clk_cnt >= I2C_DIV - 1) begin
            clk_cnt <= 16'd0;
            if (phase >= 2'd3)
                phase <= 2'd0;
            else
                phase <= phase + 1'b1;
        end
        else begin
            clk_cnt <= clk_cnt + 1'b1;
        end
    end
    
    //==============================================================
    // 状态机 - 组合逻辑部分
    //==============================================================
    always @(*) begin
        case (state)
            IDLE: begin
                if (TX_DATA_VAL && !TX_BUSY)
                    next_state = START;
                else
                    next_state = IDLE;
            end
            
            START: begin
                if (phase == 2'd3 && clk_cnt >= I2C_DIV - 1)
                    next_state = BIT7;
                else
                    next_state = START;
            end
            
            BIT7: begin
                if (phase == 2'd3 && clk_cnt >= I2C_DIV - 1)
                    next_state = BIT6;
                else
                    next_state = BIT7;
            end
            
            BIT6: begin
                if (phase == 2'd3 && clk_cnt >= I2C_DIV - 1)
                    next_state = BIT5;
                else
                    next_state = BIT6;
            end
            
            BIT5: begin
                if (phase == 2'd3 && clk_cnt >= I2C_DIV - 1)
                    next_state = BIT4;
                else
                    next_state = BIT5;
            end
            
            BIT4: begin
                if (phase == 2'd3 && clk_cnt >= I2C_DIV - 1)
                    next_state = BIT3;
                else
                    next_state = BIT4;
            end
            
            BIT3: begin
                if (phase == 2'd3 && clk_cnt >= I2C_DIV - 1)
                    next_state = BIT2;
                else
                    next_state = BIT3;
            end
            
            BIT2: begin
                if (phase == 2'd3 && clk_cnt >= I2C_DIV - 1)
                    next_state = BIT1;
                else
                    next_state = BIT2;
            end
            
            BIT1: begin
                if (phase == 2'd3 && clk_cnt >= I2C_DIV - 1)
                    next_state = BIT0;
                else
                    next_state = BIT1;
            end
            
            BIT0: begin
                if (phase == 2'd3 && clk_cnt >= I2C_DIV - 1)
                    next_state = STOP;
                else
                    next_state = BIT0;
            end
            
            STOP: begin
                if (phase == 2'd3 && clk_cnt >= I2C_DIV - 1)
                    next_state = IDLE;
                else
                    next_state = STOP;
            end
            
            default: next_state = IDLE;
        endcase
    end
    
    //==============================================================
    // 状态机 - 时序逻辑部分
    //==============================================================
    always @(posedge CLK or posedge RST) begin
        if (RST) begin
            state <= IDLE;
        end
        else begin
            state <= next_state;
        end
    end
    
    //==============================================================
    // 数据寄存器
    //==============================================================
    always @(posedge CLK or posedge RST) begin
        if (RST) begin
            tx_data_reg <= 8'd0;
        end
        else if (state == IDLE && TX_DATA_VAL && !TX_BUSY) begin
            tx_data_reg <= TX_DATA[7:0];  // 提取低8位
        end
    end
    
    //==============================================================
    // BUSY信号生成
    //==============================================================
    always @(posedge CLK or posedge RST) begin
        if (RST) begin
            TX_BUSY <= 1'b0;
        end
        else if (state == IDLE && TX_DATA_VAL) begin
            TX_BUSY <= 1'b1;
        end
        else if (state == STOP && next_state == IDLE) begin
            TX_BUSY <= 1'b0;
        end
    end
    
    //==============================================================
    // SCL和SDA信号生成
    //==============================================================
    always @(posedge CLK or posedge RST) begin
        if (RST) begin
            SCL <= 1'b1;
            sda_out <= 1'b1;
            sda_oe <= 1'b0;
        end
        else begin
            case (state)
                IDLE: begin
                    SCL <= 1'b1;
                    sda_out <= 1'b1;
                    sda_oe <= 1'b0;
                end
                
                START: begin
                    sda_oe <= 1'b1;
                    case (phase)
                        2'd0: begin SCL <= 1'b1; sda_out <= 1'b1; end  // SCL高，SDA高
                        2'd1: begin SCL <= 1'b1; sda_out <= 1'b0; end  // SCL高，SDA拉低(START)
                        2'd2: begin SCL <= 1'b0; sda_out <= 1'b0; end  // SCL拉低
                        2'd3: begin SCL <= 1'b0; sda_out <= 1'b0; end  // SCL低
                    endcase
                end
                
                BIT7: begin
                    sda_oe <= 1'b1;
                    case (phase)
                        2'd0: begin SCL <= 1'b0; sda_out <= tx_data_reg[7]; end
                        2'd1: begin SCL <= 1'b1; sda_out <= tx_data_reg[7]; end
                        2'd2: begin SCL <= 1'b1; sda_out <= tx_data_reg[7]; end
                        2'd3: begin SCL <= 1'b0; sda_out <= tx_data_reg[7]; end
                    endcase
                end
                
                BIT6: begin
                    sda_oe <= 1'b1;
                    case (phase)
                        2'd0: begin SCL <= 1'b0; sda_out <= tx_data_reg[6]; end
                        2'd1: begin SCL <= 1'b1; sda_out <= tx_data_reg[6]; end
                        2'd2: begin SCL <= 1'b1; sda_out <= tx_data_reg[6]; end
                        2'd3: begin SCL <= 1'b0; sda_out <= tx_data_reg[6]; end
                    endcase
                end
                
                BIT5: begin
                    sda_oe <= 1'b1;
                    case (phase)
                        2'd0: begin SCL <= 1'b0; sda_out <= tx_data_reg[5]; end
                        2'd1: begin SCL <= 1'b1; sda_out <= tx_data_reg[5]; end
                        2'd2: begin SCL <= 1'b1; sda_out <= tx_data_reg[5]; end
                        2'd3: begin SCL <= 1'b0; sda_out <= tx_data_reg[5]; end
                    endcase
                end
                
                BIT4: begin
                    sda_oe <= 1'b1;
                    case (phase)
                        2'd0: begin SCL <= 1'b0; sda_out <= tx_data_reg[4]; end
                        2'd1: begin SCL <= 1'b1; sda_out <= tx_data_reg[4]; end
                        2'd2: begin SCL <= 1'b1; sda_out <= tx_data_reg[4]; end
                        2'd3: begin SCL <= 1'b0; sda_out <= tx_data_reg[4]; end
                    endcase
                end
                
                BIT3: begin
                    sda_oe <= 1'b1;
                    case (phase)
                        2'd0: begin SCL <= 1'b0; sda_out <= tx_data_reg[3]; end
                        2'd1: begin SCL <= 1'b1; sda_out <= tx_data_reg[3]; end
                        2'd2: begin SCL <= 1'b1; sda_out <= tx_data_reg[3]; end
                        2'd3: begin SCL <= 1'b0; sda_out <= tx_data_reg[3]; end
                    endcase
                end
                
                BIT2: begin
                    sda_oe <= 1'b1;
                    case (phase)
                        2'd0: begin SCL <= 1'b0; sda_out <= tx_data_reg[2]; end
                        2'd1: begin SCL <= 1'b1; sda_out <= tx_data_reg[2]; end
                        2'd2: begin SCL <= 1'b1; sda_out <= tx_data_reg[2]; end
                        2'd3: begin SCL <= 1'b0; sda_out <= tx_data_reg[2]; end
                    endcase
                end
                
                BIT1: begin
                    sda_oe <= 1'b1;
                    case (phase)
                        2'd0: begin SCL <= 1'b0; sda_out <= tx_data_reg[1]; end
                        2'd1: begin SCL <= 1'b1; sda_out <= tx_data_reg[1]; end
                        2'd2: begin SCL <= 1'b1; sda_out <= tx_data_reg[1]; end
                        2'd3: begin SCL <= 1'b0; sda_out <= tx_data_reg[1]; end
                    endcase
                end
                
                BIT0: begin
                    sda_oe <= 1'b1;
                    case (phase)
                        2'd0: begin SCL <= 1'b0; sda_out <= tx_data_reg[0]; end
                        2'd1: begin SCL <= 1'b1; sda_out <= tx_data_reg[0]; end
                        2'd2: begin SCL <= 1'b1; sda_out <= tx_data_reg[0]; end
                        2'd3: begin SCL <= 1'b0; sda_out <= tx_data_reg[0]; end
                    endcase
                end
                
                STOP: begin
                    sda_oe <= 1'b1;
                    case (phase)
                        2'd0: begin SCL <= 1'b0; sda_out <= 1'b0; end  // SCL低，SDA低
                        2'd1: begin SCL <= 1'b1; sda_out <= 1'b0; end  // SCL拉高
                        2'd2: begin SCL <= 1'b1; sda_out <= 1'b1; end  // SCL高，SDA拉高(STOP)
                        2'd3: begin SCL <= 1'b1; sda_out <= 1'b1; end  // 保持高电平
                    endcase
                end
                
                default: begin
                    SCL <= 1'b1;
                    sda_out <= 1'b1;
                    sda_oe <= 1'b0;
                end
            endcase
        end
    end

endmodule