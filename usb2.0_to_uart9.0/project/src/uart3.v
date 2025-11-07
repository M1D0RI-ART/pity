//本模块用于实现串口数据接收,系统频率为50Mhz，时钟周期为20ns
module uart3(
	input Clk,					//系统时钟
	input Rst_n,				//系统复位
	input rx,					//串口接收端口
	input [2:0] baud_set,	//波特率设置
	
	output reg [7:0] data,	//8位并行接收数据
	output reg rx_done,		//串口接收完成标志
	output reg uart_state	//串口接收状态标志
);
	
	reg [1:0] s0_Rx;	//同步寄存器，用于解决亚稳态问题
	reg s1_Rx;			//数据寄存器，用于判断起始位下降沿
	wire nedge;			//判断起始位下降沿
	wire START_ERR;	//起始位接收错误标志
	
	reg [15:0] cnt;			//波特率分频计数器
	reg [15:0] cnt_bpsmax;	//波特率分频计数最大值
	reg [7:0] bps_cnt;		//波特率时钟计数器
	
	reg [2:0] rx_data [7:0];//8个3位寄存器
	reg [2:0] START_BIT;
	reg [2:0] STOP_BIT;
	
	integer i;//for循环使用
	
	//二级同步寄存器，消除亚稳态
	always@(posedge Clk or negedge Rst_n)
	if(!Rst_n) 
		s0_Rx <= 2'b0;
	else
		s0_Rx <= {s0_Rx[0],rx};
		
	//数据寄存器，储存上一周期的rx
	always@(posedge Clk or negedge Rst_n)
	if(!Rst_n) 
		s1_Rx <= 1'b0;
	else
		s1_Rx <= s0_Rx[1];

	assign nedge = s1_Rx && !s0_Rx[1];
	assign START_ERR = (bps_cnt == 8'd12) && START_BIT[2];
	
	always@(posedge Clk or negedge Rst_n)//波特率选择
	if(!Rst_n)
		cnt_bpsmax <= 16'd324;//默认波特率9600
	else
		case(baud_set)
			0:cnt_bpsmax <= 16'd1562;	//波特率2400
            1:cnt_bpsmax <= 16'd780;	//波特率4800
            2:cnt_bpsmax <= 16'd390;	//波特率9600
            3:cnt_bpsmax <= 16'd194;	//波特率19200
            4:cnt_bpsmax <= 16'd97;		//波特率38400
            5:cnt_bpsmax <= 16'd64;		//波特率57600
            6:cnt_bpsmax <= 16'd32;		//波特率115200
            7:cnt_bpsmax <= 16'd14;		//波特率256000
			default:cnt_bpsmax <= 16'd324;
		endcase
		
	always@(posedge Clk or negedge Rst_n)//分频计数
	if(!Rst_n)
		cnt <= 16'd0;
	else  if(uart_state) begin
		if(cnt == cnt_bpsmax)
			cnt <= 16'd0;
		else
			cnt <= cnt + 1'b1;
	end
	else
		cnt <= 16'b0;
		
	always@(posedge Clk or negedge Rst_n)//波特率时钟计数
	if(!Rst_n)
		bps_cnt <= 8'd0;
	else if(uart_state) begin
		if(bps_cnt == 8'd159 || START_ERR)
			bps_cnt <= 8'd0;
		else if(cnt == 16'b1)
			bps_cnt <= bps_cnt + 1'b1;
		else
			bps_cnt <= bps_cnt;	
	end
	else
		bps_cnt <= 8'd0;

	always@(posedge Clk or negedge Rst_n)//数据采样接收
	if(!Rst_n) begin
		START_BIT <= 3'b0;
		for(i=0;i<8;i=i+1)
			rx_data[i] <= 3'b0;
		STOP_BIT <= 3'b0;
	end
	else if(cnt == 16'b1) begin
		case(bps_cnt)
			0:begin
				START_BIT <= 3'b0;
				for(i=0;i<8;i=i+1)
					rx_data[i] <= 3'b0;
				STOP_BIT <= 3'b0;
			end
			  5,  6,  7,  8,  9, 10, 11: START_BIT  <= START_BIT  + s0_Rx[1];
			 21, 22, 23, 24, 25, 26, 27: rx_data[0] <= rx_data[0] + s0_Rx[1];
			 37, 38, 39, 40, 41, 42, 43: rx_data[1] <= rx_data[1] + s0_Rx[1];
			 53, 54, 55, 56, 57, 58, 59: rx_data[2] <= rx_data[2] + s0_Rx[1];
			 69, 70, 71, 72, 73, 74, 75: rx_data[3] <= rx_data[3] + s0_Rx[1];
			 85, 86, 87, 88, 89, 90, 91: rx_data[4] <= rx_data[4] + s0_Rx[1];
			101,102,103,104,105,106,107: rx_data[5] <= rx_data[5] + s0_Rx[1];
			117,118,119,120,121,122,123: rx_data[6] <= rx_data[6] + s0_Rx[1];
			133,134,135,136,137,138,139: rx_data[7] <= rx_data[7] + s0_Rx[1];
			149,150,151,152,153,154,155: STOP_BIT   <= STOP_BIT   + s0_Rx[1];
			default;
		endcase
	end
	else begin
		START_BIT <= START_BIT;
		for(i=0;i<8;i=i+1)
			rx_data[i] <= rx_data[i];
		STOP_BIT <= STOP_BIT;	
	end
	
	always@(posedge Clk or negedge Rst_n)//采样数据解码
	if(!Rst_n)	
		data <= 8'b0;
	else if(bps_cnt == 8'd159)
		for(i=0;i<8;i=i+1)
			data[i] <= rx_data[i][2];
	else
		data <= data;

	always@(posedge Clk or negedge Rst_n)
	if(!Rst_n)
		rx_done <= 1'b0;
	else	if(bps_cnt == 8'd159)
		rx_done <= 1'b1;
	else 
		rx_done <= 1'b0;

	always@(posedge Clk or negedge Rst_n)
	if(!Rst_n)
		uart_state <= 1'b0;
	else if(nedge)
		uart_state <= 1'b1;
	else if(bps_cnt == 8'd159 || START_ERR)
		uart_state <= 1'b0;	

endmodule
