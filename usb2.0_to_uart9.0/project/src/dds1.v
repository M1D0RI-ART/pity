module dds_module (
    clk,//输入125M时钟
    rst_n,//输入复位信号，可以直接给1
    Fword,//频率控制字
    Pword,//相位控制字
    mode_sel,//波形选择
    out_data  //输出给dac的数据
);
input clk;
input rst_n;
input [31:0]Fword;
input [11:0]Pword;
input [2:0]mode_sel;
output reg[13:0]out_data;

reg [31:0] Fword_r;

always @(posedge clk,negedge rst_n) begin//同步频率控制字
    if(!rst_n)
        Fword_r<=0;
    else
        Fword_r<=Fword;
end

reg[31:0]Pword_r;
always @(posedge clk,negedge rst_n) begin//同步相位控制字
    if(!rst_n)
        Pword_r<=0;
    else
        Pword_r<=Pword;
end

reg[31:0]Acc;//相位累加器
always @(posedge clk,negedge rst_n) begin
    if(!rst_n)
        Acc<=0;
    else
        Acc<=Acc+Fword_r;
end

reg[13:0] address;//ROM输入地址
always @(posedge clk,negedge rst_n) begin
    if(!rst_n)
        address<=0;
    else
        address<=Acc[31:20] + Pword_r;
end


wire[13:0] wave_sine;
wire[13:0] wave_square;
wire[13:0] wave_triangle;
wire[13:0] wave_sawtooth;


rom_sine rom_sine_inst(
        .dout(wave_sine), //output [13:0] dout
        .clk(clk), //input clk
        .oce(1), //input oce
        .ce(1), //input ce
        .reset(!rst_n), //input reset
        .ad(address) //input [11:0] ad
    );

rom_square rom_suqare_inst(
        .dout(wave_square), //output [13:0] dout
        .clk(clk), //input clk
        .oce(1), //input oce
        .ce(1), //input ce
        .reset(!rst_n), //input reset
        .ad(address) //input [11:0] ad
    );
rom_triangle rom_triangle_inst(
        .dout(wave_triangle), //output [13:0] dout
        .clk(clk), //input clk
        .oce(1), //input oce
        .ce(1), //input ce
        .reset(!rst_n), //input reset
        .ad(address) //input [11:0] ad
    );
rom_sawtooth rom_sawtooth_inst(
    .dout(wave_sawtooth), //output [13:0] dout
    .clk(clk), //input clk
    .oce(1), //input oce
    .ce(1), //input ce
    .reset(!rst_n), //input reset
    .ad(address) //input [11:0] ad
);

always @(posedge clk,negedge rst_n) begin
    if(!rst_n)
        out_data<=0;
    else begin
        case (mode_sel)
            3'b000: out_data<=wave_sine;
            3'b001: out_data<=wave_square;
            3'b010: out_data<=wave_triangle;
            3'b011: out_data<=wave_sawtooth;
            3'b100: out_data<= 1;
            default: out_data<=out_data;
        endcase
    end
end

    
endmodule 
    
    
    
    
    
    
    /*rom_sine your_instance_name(
        .dout(dout_o), //output [13:0] dout
        .clk(clk_i), //input clk
        .oce(oce_i), //input oce
        .ce(ce_i), //input ce
        .reset(reset_i), //input reset
        .ad(ad_i) //input [11:0] ad
    );
    Gowin_pROM_square your_instance_name(
        .dout(dout_o), //output [13:0] dout
        .clk(clk_i), //input clk
        .oce(oce_i), //input oce
        .ce(ce_i), //input ce
        .reset(reset_i), //input reset
        .ad(ad_i) //input [11:0] ad
    );
    rom_triangle your_instance_name(
        .dout(dout_o), //output [13:0] dout
        .clk(clk_i), //input clk
        .oce(oce_i), //input oce
        .ce(ce_i), //input ce
        .reset(reset_i), //input reset
        .ad(ad_i) //input [11:0] ad
    );
    rom_sawtooth your_instance_name(
        .dout(dout_o), //output [13:0] dout
        .clk(clk_i), //input clk
        .oce(oce_i), //input oce
        .ce(ce_i), //input ce
        .reset(reset_i), //input reset
        .ad(ad_i) //input [11:0] ad
    );
    */