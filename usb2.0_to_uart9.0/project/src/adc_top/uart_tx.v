module uart_tx #(
  parameter integer CLK_HZ = 50000000,
  parameter integer BAUD   = 1152000
)(
  input  wire clk,
  input  wire wr,
  input  wire [7:0] din,
  output reg  busy = 1'b0,
  output reg  tx   = 1'b1
);

  // 计算波特率分频值
  localparam integer BAUD_DIV = CLK_HZ / BAUD;
  
  // 状态定义
  localparam [1:0] IDLE  = 2'd0;
  localparam [1:0] START = 2'd1;
  localparam [1:0] DATA  = 2'd2;
  localparam [1:0] STOP  = 2'd3;
  
  reg [1:0] state = IDLE;
  reg [15:0] baud_cnt = 16'd0;
  reg [2:0] bit_cnt = 3'd0;
  reg [7:0] data_reg = 8'd0;
  
  always @(posedge clk) begin
    case (state)
      IDLE: begin
        tx <= 1'b1;           // 空闲时保持高电平
        busy <= 1'b0;         // 不忙
        baud_cnt <= 16'd0;
        bit_cnt <= 3'd0;
        
        if (wr) begin         // 检测到写使能
          data_reg <= din;    // 锁存输入数据
          busy <= 1'b1;       // 设置忙标志
          state <= START;     // 进入起始位状态
        end
      end
      
      START: begin
        tx <= 1'b0;           // 起始位为低电平
        
        if (baud_cnt == BAUD_DIV - 1) begin
          baud_cnt <= 16'd0;
          state <= DATA;      // 进入数据位状态
        end else begin
          baud_cnt <= baud_cnt + 1'b1;
        end
      end
      
      DATA: begin
        tx <= data_reg[bit_cnt];  // 发送当前数据位（LSB先发送）
        
        if (baud_cnt == BAUD_DIV - 1) begin
          baud_cnt <= 16'd0;
          
          if (bit_cnt == 3'd7) begin  // 8位数据发送完毕
            bit_cnt <= 3'd0;
            state <= STOP;            // 进入停止位状态
          end else begin
            bit_cnt <= bit_cnt + 1'b1;  // 下一个数据位
          end
        end else begin
          baud_cnt <= baud_cnt + 1'b1;
        end
      end
      
      STOP: begin
        tx <= 1'b1;           // 停止位为高电平
        
        if (baud_cnt == BAUD_DIV - 1) begin
          baud_cnt <= 16'd0;
          state <= IDLE;      // 返回空闲状态
        end else begin
          baud_cnt <= baud_cnt + 1'b1;
        end
      end
      
      default: state <= IDLE;
    endcase
  end

endmodule