module pwm_out (
    input clk,                  // 60MHz系统时钟
    input [23:0] frq,          // PWM频率值(Hz)
    input [7:0] xinxi,         // 高3位:通道号(0-7), 低5位:占空比级数(0-20)
    input data_val,            // 数据有效信号(单时钟周期脉冲)
    output reg [7:0] pout      // 8通道PWM输出
);

parameter CLK_FREQ = 60000000;  // 系统时钟频率 60MHz

// 8个通道的寄存器
reg [31:0] period [0:7];       // 各通道的周期计数值
reg [31:0] compare [0:7];      // 各通道的占空比比较值
reg [31:0] cnt [0:7];          // 各通道的计数器

wire [2:0] channel;            // 当前配置的通道号
wire [4:0] duty_level;         // 占空比级数(0-20)

integer i;

// 解析输入信号
assign channel = xinxi[7:5];
assign duty_level = xinxi[4:0];

// 当data_val有效时，更新对应通道的参数
always @(posedge clk) begin
    if (data_val) begin
        if (frq == 0) begin
            // 频率为0时，关闭该通道
            period[channel] <= 32'd0;
            compare[channel] <= 32'd0;
        end else begin
            // 计算周期: period = CLK_FREQ / frq - 1
            period[channel] <= CLK_FREQ / frq - 1;
            
            // 计算占空比比较值
            // duty_level: 0-20 对应 0%-100% (每级5%)
            if (duty_level > 5'd20) begin
                // 大于20时，占空比为100%
                compare[channel] <= CLK_FREQ / frq - 1;
            end else begin
                // compare = period * (duty_level / 20)
                compare[channel] <= ((CLK_FREQ / frq) * duty_level) / 20;
            end
        end
    end
end

// 为每个通道生成PWM波形
always @(posedge clk) begin
    for (i = 0; i < 8; i = i + 1) begin
        if (period[i] == 0) begin
            // 周期为0时，输出低电平
            cnt[i] <= 32'd0;
            pout[i] <= 1'b0;
        end else begin
            // 计数器递增
            if (cnt[i] >= period[i]) begin
                cnt[i] <= 32'd0;
            end else begin
                cnt[i] <= cnt[i] + 1;
            end
            
            // PWM输出：计数值小于比较值时输出高电平
            if (cnt[i] < compare[i]) begin
                pout[i] <= 1'b1;
            end else begin
                pout[i] <= 1'b0;
            end
        end
    end
end

endmodule