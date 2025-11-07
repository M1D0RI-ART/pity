//============================================================================
// 模块名称: ceshi (优化版 - 只输出计数器值)
// 功能描述: 等精度测量法 - 只测量计数器值，不计算频率和占空比
// 优化内容:
//   1. 移除频率和占空比的计算逻辑，大幅减少资源占用
//   2. 只输出原始计数器值：fs_cnt, fx_cnt, high_cnt
//   3. 计算工作转移到上位机完成
//============================================================================

module ceshi(   
    input                 clk_fs ,      // 基准时钟（60MHz）
    input                 rst_n  ,      // 复位信号（低电平有效）
    input                 clk_fx ,      // 被测信号
    
    output   reg [31:0]   fs_cnt_out,   // 基准时钟计数输出
    output   reg [31:0]   fx_cnt_out,   // 被测信号计数输出
    output   reg [31:0]   high_cnt_out, // 高电平计数输出
    output   reg          data_valid    // 数据有效标志
);

//==============================================================
// 参数定义
//==============================================================
parameter   CLK_FS    = 26'd60_000_000;    // 基准时钟频率
parameter   GATE_TIME = 16'd20000;           // 门控时间

//==============================================================
// 内部信号定义
//==============================================================
// 闸门相关
reg                 gate_fx     ;   
reg                 gate_fs     ;   
reg                 gate_fs_r   ;   
reg                 gate_fs_d0  ;   
reg                 gate_fs_d1  ;   
reg                 gate_fx_d0  ;   
reg                 gate_fx_d1  ;   
reg    [15:0]       gate_cnt    ;   

// 计数器相关
reg    [31:0]       fs_cnt      ;   
reg    [31:0]       fs_cnt_temp ;   
reg    [31:0]       fx_cnt      ;   
reg    [31:0]       fx_cnt_temp ;   

// 占空比测量相关
reg                 clk_fx_d0   ;   
reg                 clk_fx_d1   ;   
reg    [31:0]       high_cnt_temp;  
reg    [31:0]       high_cnt    ;   

//==============================================================
// 下降沿检测
//==============================================================
wire neg_gate_fs = gate_fs_d1 & (~gate_fs_d0);
wire neg_gate_fx = gate_fx_d1 & (~gate_fx_d0);

//==============================================================
// 被测时钟域：闸门下降沿检测
//==============================================================
always @(posedge clk_fx or negedge rst_n) begin
    if(!rst_n) begin
        gate_fx_d0 <= 1'b0;
        gate_fx_d1 <= 1'b0;
    end
    else begin
        gate_fx_d0 <= gate_fx;
        gate_fx_d1 <= gate_fx_d0;
    end
end

//==============================================================
// 基准时钟域：闸门下降沿检测
//==============================================================
always @(posedge clk_fs or negedge rst_n) begin
    if(!rst_n) begin
        gate_fs_d0 <= 1'b0;
        gate_fs_d1 <= 1'b0;
    end
    else begin
        gate_fs_d0 <= gate_fs;
        gate_fs_d1 <= gate_fs_d0;
    end
end

//==============================================================
// 被测时钟域：闸门计数器
//==============================================================
always @(posedge clk_fx or negedge rst_n) begin
    if(!rst_n)
        gate_cnt <= 16'd0; 
    else if(gate_cnt == GATE_TIME * 2)
        gate_cnt <= 16'd0;
    else 
        gate_cnt <= gate_cnt + 1'b1;
end

//==============================================================
// 被测时钟域：闸门信号生成
//==============================================================
always @(posedge clk_fx or negedge rst_n) begin
    if(!rst_n)
        gate_fx <= 1'b0;     
    else if(gate_cnt == GATE_TIME)
        gate_fx <= 1'b1;
    else if(gate_cnt == GATE_TIME * 2)
        gate_fx <= 1'b0;
    else 
        gate_fx <= gate_fx;
end

//==============================================================
// 闸门跨时钟域同步
//==============================================================
always @(posedge clk_fs or negedge rst_n) begin
    if(!rst_n) begin
        gate_fs_r <= 1'b0;
        gate_fs   <= 1'b0;
    end
    else begin
        gate_fs_r <= gate_fx;
        gate_fs   <= gate_fs_r;
    end
end

//==============================================================
// 被测时钟域：被测信号计数
//==============================================================
always @(posedge clk_fx or negedge rst_n) begin
    if(!rst_n) begin
        fx_cnt_temp <= 32'd0;
        fx_cnt <= 32'd0;
    end
    else if(gate_fx)
        fx_cnt_temp <= fx_cnt_temp + 1'b1;
    else if(neg_gate_fx) begin
        fx_cnt_temp <= 32'd0;
        fx_cnt <= fx_cnt_temp;
    end
end

//==============================================================
// 基准时钟域：基准时钟计数
//==============================================================
always @(posedge clk_fs or negedge rst_n) begin
    if(!rst_n) begin
        fs_cnt_temp <= 32'd0;
        fs_cnt <= 32'd0;
    end
    else if(gate_fs)
        fs_cnt_temp <= fs_cnt_temp + 1'b1;
    else if(neg_gate_fs) begin
        fs_cnt_temp <= 32'd0;
        fs_cnt <= fs_cnt_temp;
    end
end

//==============================================================
// 占空比测量：被测信号同步
//==============================================================
always @(posedge clk_fs or negedge rst_n) begin
    if(!rst_n) begin
        clk_fx_d0 <= 1'b0;
        clk_fx_d1 <= 1'b0;
    end
    else begin
        clk_fx_d0 <= clk_fx;
        clk_fx_d1 <= clk_fx_d0;
    end
end

//==============================================================
// 占空比测量：高电平计数
//==============================================================
always @(posedge clk_fs or negedge rst_n) begin
    if(!rst_n) begin
        high_cnt_temp <= 32'd0;
        high_cnt <= 32'd0;
    end
    else if(gate_fs) begin
        if(clk_fx_d1)
            high_cnt_temp <= high_cnt_temp + 1'b1;
    end
    else if(neg_gate_fs) begin
        high_cnt <= high_cnt_temp;
        high_cnt_temp <= 32'd0;
    end
end

//==============================================================
// 输出计数器值（无需计算）
//==============================================================
always @(posedge clk_fs or negedge rst_n) begin
    if(!rst_n) begin
        fs_cnt_out <= 32'd0;
        fx_cnt_out <= 32'd0;
        high_cnt_out <= 32'd0;
        data_valid <= 1'b0;
    end
    else begin
        if(neg_gate_fs) begin
            // 闸门结束，锁存所有计数器值
            fs_cnt_out <= fs_cnt;
            fx_cnt_out <= fx_cnt;
            high_cnt_out <= high_cnt;
            data_valid <= 1'b1;  // 拉高数据有效信号
        end
        else begin
            data_valid <= 1'b0;  // 其他时间保持低
        end
    end
end

endmodule