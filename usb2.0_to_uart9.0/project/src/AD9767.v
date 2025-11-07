module AD9767 (
    clk_50M,
    rst_n,
    ch,
    Pw,
    Fw,
    M_sel,
    WT0,
    WT1,
    clk0,
    clk1,
    out0,
    out1
);

// 端口声明
input clk_50M;
input rst_n;
input ch;
input [11:0] Pw;
input [31:0] Fw;
input [2:0] M_sel;
output WT0;
output WT1;
output clk0;
output clk1;
output reg [13:0] out0;
output reg [13:0] out1;

// 内部信号
wire clk_125M;
wire locked;
wire Reset_n;

// 50M时钟域的参数寄存器
reg [11:0] Pw0;
reg [11:0] Pw1;
reg [31:0] Fw0;
reg [31:0] Fw1;
reg [2:0] M_sel0;
reg [2:0] M_sel1;

// 125M时钟域的同步寄存器（CDC处理）
reg [11:0] Pw0_sync;
reg [11:0] Pw1_sync;
reg [31:0] Fw0_sync;
reg [31:0] Fw1_sync;
reg [2:0] M_sel0_sync;
reg [2:0] M_sel1_sync;

// DDS输出信号
wire [13:0] outa;
wire [13:0] outb;

// 打拍寄存器
reg [13:0] Data0_r0;
reg [13:0] Data0_r1;
reg [13:0] Data0_r2;
reg [13:0] Data1_r0;
reg [13:0] Data1_r1;
reg [13:0] Data1_r2;

//=============================================================================
// PLL模块 - 生成125M时钟
//=============================================================================
assign Reset_n = locked;

Gowin_PLL_125M Gowin_PLL_125M_inst(
    .lock(locked),           // output lock
    .clkout0(clk_125M),      // output clkout0
    .clkin(clk_50M),         // input clkin
    .reset(~rst_n)           // input reset
);

//=============================================================================
// 50M时钟域 - 参数更新逻辑
//=============================================================================
always @(posedge clk_50M or negedge rst_n) begin
    if(!rst_n) begin
        Pw0 <= 12'd0;
        Pw1 <= 12'd0;
        Fw0 <= 32'd0;
        Fw1 <= 32'd0;
        M_sel0 <= 3'd0;
        M_sel1 <= 3'd0;
    end
    else begin
        if(ch == 1'b1) begin
            // 通道1更新
            Pw1 <= Pw;
            Fw1 <= Fw;
            M_sel1 <= M_sel;
        end
        else begin
            // 通道0更新
            Pw0 <= Pw;
            Fw0 <= Fw;
            M_sel0 <= M_sel;
        end
    end
end

//=============================================================================
// 跨时钟域同步 - 从50M到125M
//=============================================================================
always @(posedge clk_125M or negedge Reset_n) begin
    if(!Reset_n) begin
        Pw0_sync <= 12'd0;
        Pw1_sync <= 12'd0;
        Fw0_sync <= 32'd0;
        Fw1_sync <= 32'd0;
        M_sel0_sync <= 3'd0;
        M_sel1_sync <= 3'd0;
    end
    else begin
        Pw0_sync <= Pw0;
        Pw1_sync <= Pw1;
        Fw0_sync <= Fw0;
        Fw1_sync <= Fw1;
        M_sel0_sync <= M_sel0;
        M_sel1_sync <= M_sel1;
    end
end

//=============================================================================
// DDS模块实例化
//=============================================================================
dds_module dds_module_inst0 (
    .clk(clk_125M),
    .rst_n(Reset_n),
    .Fword(Fw0_sync),        // 使用同步后的信号
    .Pword(Pw0_sync),        // 使用同步后的信号
    .mode_sel(M_sel0_sync),  // 使用同步后的信号
    .out_data(outa)
);

dds_module dds_module_inst1 (
    .clk(clk_125M),
    .rst_n(Reset_n),
    .Fword(Fw1_sync),        // 使用同步后的信号
    .Pword(Pw1_sync),        // 使用同步后的信号
    .mode_sel(M_sel1_sync),  // 使用同步后的信号
    .out_data(outb)
);

//=============================================================================
// 数据打拍输出 - 提高稳定性
//=============================================================================
always @(posedge clk_125M or negedge Reset_n) begin
    if(!Reset_n) begin
        Data0_r0 <= 14'd0;
        Data0_r1 <= 14'd0;
        Data0_r2 <= 14'd0;
        out0 <= 14'd0;
        Data1_r0 <= 14'd0;
        Data1_r1 <= 14'd0;
        Data1_r2 <= 14'd0;
        out1 <= 14'd0;
    end
    else begin
        // 通道0数据流水线
        Data0_r0 <= outa;
        Data0_r1 <= Data0_r0;
        Data0_r2 <= Data0_r1;
        out0 <= Data0_r2;
        
        // 通道1数据流水线
        Data1_r0 <= outb;
        Data1_r1 <= Data1_r0;
        Data1_r2 <= Data1_r1;
        out1 <= Data1_r2;
    end
end

//=============================================================================
// 输出时钟和写使能信号
//=============================================================================
assign clk0 = clk_125M;
assign clk1 = clk_125M;
assign WT0 = clk_125M;
assign WT1 = clk_125M;

endmodule