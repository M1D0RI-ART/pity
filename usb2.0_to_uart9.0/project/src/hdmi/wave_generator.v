// =====================================================================
// 波形显示模块 - 精简版（无调试代码）
// 适用于0-5V ADC采集，16位分辨率
// =====================================================================
module wave_generator #(
    parameter DISP_WIDTH  = 800,
    parameter DISP_HEIGHT = 480,
    parameter ADC_BIT     = 16,
    parameter DC_OFFSET   = 32768,  // ADC直流偏置（2.5V对应值）
    parameter GAIN        = 8       // 修改：增益倍数从默认8改为8（可根据需要继续调整）
)(
    input  wire                 clk,          // 系统时钟
    input  wire                 rst_n,        // 复位信号（低有效）
    input  wire [ADC_BIT-1:0]   fifo_rdata,   // FIFO读出的ADC数据
    output reg                  fifo_rd_en,   // FIFO读使能
    input  wire                 fifo_empty,   // FIFO空标志
    input  wire [11:0]          disp_h_addr,  // 当前扫描的X坐标（0-799）
    input  wire [11:0]          disp_v_addr,  // 当前扫描的Y坐标（0-479）
    input  wire                 disp_data_req,// 显示数据请求信号
    output reg [23:0]           disp_data     // RGB888格式的显示数据
);

// ═════════════════════════════════════════════════════════════════════
// 存储结构
// ═════════════════════════════════════════════════════════════════════

reg [11:0] waveform_y [0:DISP_WIDTH-1];  // 存储每个X坐标对应的Y值
reg [9:0]  sample_index;                 // 采样写入位置索引


// ═════════════════════════════════════════════════════════════════════
// FIFO读控制
// ═════════════════════════════════════════════════════════════════════

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        fifo_rd_en   <= 1'b0;
        sample_index <= 10'd0;
    end else begin
        // 每帧开始时重新采样
        if (disp_h_addr == 0 && disp_v_addr == 0) begin
            sample_index <= 10'd0;
        end
        
        // 采样控制
        if (sample_index < DISP_WIDTH && !fifo_empty) begin
            fifo_rd_en   <= 1'b1;
            sample_index <= sample_index + 1;
        end else begin
            fifo_rd_en   <= 1'b0;
        end
    end
end


// ═════════════════════════════════════════════════════════════════════
// ADC数据缩放
// ═════════════════════════════════════════════════════════════════════

reg [11:0]                adc_scaled;      // 缩放后的Y坐标值
reg                       data_valid;      // 数据有效标志
reg signed [ADC_BIT:0]    centered_data;   // 去直流偏置后的数据
reg signed [ADC_BIT+4:0]  amplified_data;  // 放大后的数据
reg signed [11:0]         mapped_y;        // 映射到屏幕的Y坐标

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        adc_scaled <= DISP_HEIGHT / 2;
        data_valid <= 1'b0;
    end else begin
        data_valid <= fifo_rd_en;
        
        if (data_valid) begin
            // 步骤1：去除直流偏置
            centered_data = $signed({1'b0, fifo_rdata}) - $signed({1'b0, DC_OFFSET});
            
            // 步骤2：应用增益（GAIN控制波形幅值）
            amplified_data = centered_data * $signed(GAIN);
            
            // 步骤3：映射到屏幕坐标
            mapped_y = $signed(DISP_HEIGHT / 2) - (amplified_data >>> 7);
            
            // 步骤4：限幅保护
            if (mapped_y < 0)
                adc_scaled <= 12'd0;
            else if (mapped_y >= DISP_HEIGHT)
                adc_scaled <= DISP_HEIGHT - 1;
            else
                adc_scaled <= mapped_y[11:0];
        end
    end
end


// ═════════════════════════════════════════════════════════════════════
// 数据写入数组
// ═════════════════════════════════════════════════════════════════════

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        // 复位时不需要特殊处理
    end else begin
        if (data_valid && sample_index > 0 && sample_index <= DISP_WIDTH) begin
            waveform_y[sample_index - 1] <= adc_scaled;
        end
    end
end


// ═════════════════════════════════════════════════════════════════════
// 读取数组
// ═════════════════════════════════════════════════════════════════════

reg [11:0] current_wave_y;

always @(posedge clk) begin
    if (disp_data_req && disp_h_addr < DISP_WIDTH) begin
        current_wave_y <= waveform_y[disp_h_addr];
    end else begin
        current_wave_y <= DISP_HEIGHT / 2;
    end
end


// ═════════════════════════════════════════════════════════════════════
// 显示逻辑
// ═════════════════════════════════════════════════════════════════════

parameter LINE_WIDTH = 2;  // 波形线宽

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        disp_data <= 24'h000000;
    end else if (disp_data_req) begin
        // 波形
        if ((disp_v_addr >= current_wave_y - LINE_WIDTH) && 
            (disp_v_addr <= current_wave_y + LINE_WIDTH)) begin
            disp_data <= 24'hFF0000;  // 红色波形
        end 
        // 中间参考线
        else if ((disp_v_addr >= DISP_HEIGHT/2 - 1) && 
                 (disp_v_addr <= DISP_HEIGHT/2 + 1)) begin
            disp_data <= 24'h00FF00;  // 绿色参考线
        end 
        // 背景
        else begin
            disp_data <= 24'h000000;  // 黑色背景
        end
    end else begin
        disp_data <= 24'h000000;
    end
end

endmodule