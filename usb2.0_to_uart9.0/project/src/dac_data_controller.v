module dac_data_controller (
    input clk,
    input [48:0] data,
    input data_val,
    output reg ch,
    output reg [2:0] wave_mode,
    output reg [11:0] phase,
    output reg [31:0] frq
);
parameter CLK_FREQ = 125000000;  // 修改为125MHz
localparam [26:0] FREQ_COEF = 27'd36036772;  // 根据新时钟频率调整系数

// 增加中间寄存器缓冲
reg [58:0] freq_temp;
reg [31:0] frq_temp;
reg ch_temp;
reg [2:0] wave_mode_temp;
reg [11:0] phase_temp;
reg update_flag;  // 数据更新标志

// 第一阶段：接收数据并计算
always @(posedge clk) begin
    if (data_val) begin
        ch_temp <= data[47];
        wave_mode_temp <= data[46:44];
        phase_temp <= data[43:32];
        
        // 计算频率
        freq_temp <= data[31:0] * FREQ_COEF;
        update_flag <= 1'b1;  // 标记需要更新
    end else begin
        update_flag <= 1'b0;
    end
end

// 第二阶段：同步更新所有输出
always @(posedge clk) begin
    if (update_flag) begin
        ch <= ch_temp;
        wave_mode <= wave_mode_temp;
        phase <= phase_temp;
        frq <= freq_temp[51:20];  // 此时freq_temp已经计算完成
    end
end

endmodule