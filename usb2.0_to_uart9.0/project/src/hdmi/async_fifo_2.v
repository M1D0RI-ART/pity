module async_fifo_2 #(
  parameter W = 16,                 // data width
  parameter A = 12                  // 2^A depth (4096 when A=12)
)(
  input  wire             wr_clk,   //写时钟
  input  wire             rd_clk,   //读时钟
  input  wire             rst,      //sync reset both domains (tie 0 if unused)

  input  wire             wr_en,    //写使能信号（高有效），wr_en=1且 FIFO 非满时，数据被写入
  input  wire [W-1:0]     din,      //待写入的数据
  output wire             full,     //满标志（高有效），full=1表示 FIFO 已满，禁止写入

  input  wire             rd_en,    //读使能信号（高有效），rd_en=1且 FIFO 非空时，读取数据
  output reg  [W-1:0]     dout,     //读出的数据（位宽W）
  output wire             empty     //空标志（高有效），empty=1表示 FIFO 为空，禁止读取
);

  localparam DEPTH = (1<<A);

  // memory
  (* ram_style="block" *) reg [W-1:0] mem [0:DEPTH-1];

  // write domain
  reg [A:0] wbin=0, wgray=0;                            //写指针
  reg [A:0] rgray_sync_w1=0, rgray_sync_w2=0;           //读指针寄存器

  wire winc = wr_en & ~full;                            //写增量信号，实际写入信号，仅当wr_en=1且FIFO未满时才写入
  wire [A:0] wbin_next  = wbin + winc;
  wire [A:0] wgray_next = (wbin_next>>1) ^ wbin_next;

  always @(posedge wr_clk) begin
    if (rst) begin 
        wbin<=0;
        wgray<=0;
        rgray_sync_w1<=0; 
        rgray_sync_w2<=0; end
    else begin
        rgray_sync_w1 <= rgray;
        rgray_sync_w2 <= rgray_sync_w1;
    if (winc) mem[wbin[A-1:0]] <= din;
        wbin  <= wbin_next;
        wgray <= wgray_next;
    end
  end

// read domain
  reg [A:0] rbin=0, rgray=0;                           //读指针
  reg [A:0] wgray_sync_r1=0, wgray_sync_r2=0;          //写指针寄存器

  wire rinc = rd_en & ~empty;                          //读增量信号
  wire [A:0] rbin_next  = rbin + rinc;
  wire [A:0] rgray_next = (rbin_next>>1) ^ rbin_next;

  always @(posedge rd_clk) begin
    if (rst) begin 
        rbin<=0; 
        rgray<=0; 
        wgray_sync_r1<=0; 
        wgray_sync_r2<=0; 
        dout<=0; 
    end
    else begin
      wgray_sync_r1 <= wgray;
      wgray_sync_r2 <= wgray_sync_r1;
      dout <= mem[rbin[A-1:0]];
      rbin  <= rbin_next;
      rgray <= rgray_next;
    end
  end

  // flags
  assign empty = (rgray == wgray_sync_r2);
  assign full  = (wgray_next == {~rgray_sync_w2[A:A-1], rgray_sync_w2[A-2:0]});
endmodule
