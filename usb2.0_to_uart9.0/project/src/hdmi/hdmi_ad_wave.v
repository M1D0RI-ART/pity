module hdmi_ad_wave(
    // -------------------------- 输入端口（新增AD相关+原有HDMI输入） --------------------------
    input  wire        clk,        // 原有：50MHz系统时钟（给PLL）
    input  wire        rst_n,      // 原有：全局复位（低有效）
    input  wire        dco,        // 新增：AD数据时钟（来自AD9226芯片，如65MHz）
    input  wire [11:0] adc_d,      // 新增：AD12位原始数据（来自AD9226芯片D0~D11）
    
    // -------------------------- 输出端口（完全保留原有HDMI输出） --------------------------
    output wire        led,        // 原有：PLL锁定指示灯（高有效=PLL锁定）
    output wire        tmds_clk_p, // 原有：HDMI时钟差分正
    output wire        tmds_clk_n, // 原有：HDMI时钟差分负
    output wire [2:0]  tmds_data_p,// 原有：HDMI数据差分正（RGB）
    output wire [2:0]  tmds_data_n // 原有：HDMI数据差分负（RGB）
);

    // -------------------------- 中间信号定义（衔接各模块） --------------------------
    // 1. PLL时钟信号（原有）
    wire clk_vga;     // HDMI像素时钟（33MHz，给disp_driver、FIFO读时钟）
    wire clk_vgax5;   // HDMI5倍编码时钟（165MHz，给dvi_encoder）
    wire pll_lock;    // PLL锁定标志（给复位、led）
    
    // 2. 显示时序信号（原有）
    wire [11:0] hcount;         // 水平像素坐标（0~799，来自disp_driver）
    wire [11:0] vcount;         // 垂直像素坐标（0~479，来自disp_driver）
    wire [23:0] disp_data;      // 24位RGB颜色数据（来自wave_generator，给disp_driver）
    wire disp_data_req;         // 数据请求（来自disp_driver，给wave_generator）
    wire video_hs;              // 行同步（来自disp_driver，给dvi_encoder）
    wire video_vs;              // 场同步（来自disp_driver，给dvi_encoder）
    wire video_de;              // 数据有效（来自disp_driver，给dvi_encoder）
    wire [7:0] video_r;         // 红色通道（来自disp_driver，给dvi_encoder）
    wire [7:0] video_g;         // 绿色通道（来自disp_driver，给dvi_encoder）
    wire [7:0] video_b;         // 蓝色通道（来自disp_driver，给dvi_encoder）
    
    // 3. AD采集+FIFO缓冲信号（新增）
    wire [15:0] fifo_din;       // FIFO写数据（来自ad9226_capture的wdata）
    wire [15:0] fifo_dout;      // FIFO读数据（给wave_generator的ad_data）
    wire fifo_we;               // FIFO写使能（来自ad9226_capture的we）
    wire fifo_rd_en;            // FIFO读使能（给async_fifo的rd_en）
    wire fifo_empty;            // FIFO空标志（来自async_fifo的empty）
    wire fifo_full;             // FIFO满标志（来自async_fifo的full，可选调试用）

    // -------------------------- 1. 实例化PLL（原有，完全不变） --------------------------
    Gowin_PLL Gowin_PLL(
        .lock(pll_lock),    // 输出：PLL锁定标志
        .clkout0(clk_vga),  // 输出：33MHz像素时钟
        .clkout1(clk_vgax5),// 输出：165MHz5倍编码时钟
        .clkin(clk)         // 输入：50MHz系统时钟
    );
    assign led = pll_lock;  // PLL锁定后，led常亮（原逻辑保留）

    // -------------------------- 2. 实例化AD采集+位宽扩展模块（新增） --------------------------
    ad9226_capture ad_capture(
        .dco(dco),          // 输入：AD数据时钟（来自AD9226）
        .din(adc_d),        // 输入：AD12位原始数据（来自AD9226）
        .wdata(fifo_din),   // 输出：16位扩展数据（给FIFO的din）
        .we(fifo_we)        // 输出：写使能（给FIFO的wr_en）
        // 可选：新增rst_n端口，接 pll_lock（复位逻辑）
        // .rst_n(pll_lock)
    );

    // -------------------------- 3. 实例化异步FIFO（新增） --------------------------
    async_fifo #(
        .WIDTH(16),         // 数据位宽（16位，匹配ad_capture输出）
        .ADDR(12)           // 地址位宽（深度4096，足够缓冲）
    ) async_fifo_inst(
        // 写端口（AD侧，时钟dco）
        .wr_clk(dco),       // 写时钟=AD数据时钟
        .wr_rst_n(pll_lock),// 写侧复位=PLL锁定（确保时钟稳定后再写）
        .wr_en(fifo_we),    // 写使能=AD采集使能
        .din(fifo_din),     // 写数据=AD扩展后的数据
        .full(fifo_full),   // 写满标志（调试用，可选接LED）
        
        // 读端口（HDMI侧，时钟clk_vga）
        .rd_clk(clk_vga),   // 读时钟=HDMI像素时钟
        .rd_rst_n(pll_lock),// 读侧复位=PLL锁定（与写侧同步）
        .rd_en(fifo_rd_en), // 读使能=HDMI数据请求（disp_data_req）
        .dout(fifo_dout),   // 读数据=给波形模块的AD数据
        .empty(fifo_empty)  // 读空标志（FIFO无数据时置1）
    );

    // -------------------------- 4. 实例化波形生成模块（新增，替换原color_bar） --------------------------
    wave_generator #(
        .DISP_WIDTH(800),   // 水平分辨率（匹配disp_parameter_cfg.v）
        .DISP_HEIGHT(480),  // 垂直分辨率（匹配disp_parameter_cfg.v）
        .AD_WIDTH(12)       // AD数据位宽（12位，匹配AD9226）
    ) wave_gen(
        .disp_h_addr(hcount),      // 输入：水平像素坐标（来自disp_driver）
        .disp_v_addr(vcount),      // 输入：垂直像素坐标（来自disp_driver）
        .disp_data_req(disp_data_req),// 输入：数据请求（来自disp_driver）
        .ad_data(fifo_dout[11:0]), // 输入：AD12位原始数据（来自FIFO dout低12位）
        .disp_data(disp_data)      // 输出：24位RGB颜色（给disp_driver）
    );

    // -------------------------- 5. FIFO读使能控制（新增，关键！） --------------------------
    // 逻辑：HDMI需要数据（disp_data_req=1）且FIFO非空（fifo_empty=0）时，才读FIFO
    assign fifo_rd_en = disp_data_req && !fifo_empty;

    // -------------------------- 6. 实例化显示驱动（原有，完全不变） --------------------------
    disp_driver disp_driver(
        .ClkDisp(clk_vga),
        .Rst_n(pll_lock),    // 用PLL锁定作为复位（确保时钟稳定后再工作）
        .Data(disp_data),
        .DataReq(disp_data_req),
        .H_Addr(hcount),
        .V_Addr(vcount),
        .Disp_HS(video_hs),
        .Disp_VS(video_vs),
        .Disp_Red(video_r),
        .Disp_Green(video_g),
        .Disp_Blue(video_b),
        .Disp_DE(video_de),
        .Disp_PCLK()
    );

    // -------------------------- 7. 实例化HDMI编码器（原有，完全不变） --------------------------
    dvi_encoder u_dvi_encoder(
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

endmodule