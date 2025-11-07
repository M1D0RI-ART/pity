//===========================================
// SPI Master Module
//===========================================
module spi
#(
    parameter CLK_FREQ = 60000000  // System clock frequency in Hz
)
(
    input              CLK,           // System clock
    input              RST,           // Reset
    // SPI Configuration
    input  [31:0]      SPI_CLK_DIV,   // SPI clock divider
    input  [1:0]       SPI_MODE,      // SPI mode: {CPOL, CPHA}
    input  [7:0]       SPI_DATA_BITS, // Data bits: 8 or 16
    // User data interface
    input  [15:0]      TX_DATA,       // Transmit data
    input              TX_DATA_VAL,   // Transmit data valid
    output             TX_BUSY,       // Transmitter busy
    output reg [15:0]  RX_DATA,       // Received data
    output reg         RX_DATA_VAL,   // Received data valid
    // SPI interface
    output reg         SPI_SCLK,      // SPI clock
    output reg         SPI_MOSI,      // Master out slave in
    input              SPI_MISO,      // Master in slave out
    output reg         SPI_CS_N       // Chip select (active low)
);

    // SPI mode parameters
    wire CPOL = SPI_MODE[1];  // Clock polarity
    wire CPHA = SPI_MODE[0];  // Clock phase

    // State machine
    localparam IDLE      = 3'd0;
    localparam SETUP     = 3'd1;
    localparam TRANSFER  = 3'd2;
    localparam HOLD      = 3'd3;
    localparam DONE      = 3'd4;

    reg [2:0]  state;
    reg [2:0]  next_state;
    reg [31:0] clk_counter;
    reg [4:0]  bit_counter;
    reg [15:0] tx_shift_reg;
    reg [15:0] rx_shift_reg;
    reg [7:0]  data_bits_reg;
    reg        sclk_enable;
    reg        shift_enable;
    
    // Busy signal
    assign TX_BUSY = (state != IDLE);

    // Clock divider for SPI clock generation
    reg spi_clk_tick;
    always @(posedge CLK or posedge RST) begin
        if (RST) begin
            clk_counter <= 32'd0;
            spi_clk_tick <= 1'b0;
        end else begin
            if (sclk_enable) begin
                if (clk_counter >= SPI_CLK_DIV - 1) begin
                    clk_counter <= 32'd0;
                    spi_clk_tick <= 1'b1;
                end else begin
                    clk_counter <= clk_counter + 1'b1;
                    spi_clk_tick <= 1'b0;
                end
            end else begin
                clk_counter <= 32'd0;
                spi_clk_tick <= 1'b0;
            end
        end
    end

    // Half period tick for SCLK generation
    reg half_period_tick;
    reg [31:0] half_clk_counter;
    always @(posedge CLK or posedge RST) begin
        if (RST) begin
            half_clk_counter <= 32'd0;
            half_period_tick <= 1'b0;
        end else begin
            if (sclk_enable) begin
                if (half_clk_counter >= (SPI_CLK_DIV >> 1) - 1) begin
                    half_clk_counter <= 32'd0;
                    half_period_tick <= 1'b1;
                end else begin
                    half_clk_counter <= half_clk_counter + 1'b1;
                    half_period_tick <= 1'b0;
                end
            end else begin
                half_clk_counter <= 32'd0;
                half_period_tick <= 1'b0;
            end
        end
    end

    // State machine - sequential
    always @(posedge CLK or posedge RST) begin
        if (RST) begin
            state <= IDLE;
        end else begin
            state <= next_state;
        end
    end

    // State machine - combinational
    always @(*) begin
        next_state = state;
        case (state)
            IDLE: begin
                if (TX_DATA_VAL) begin
                    next_state = SETUP;
                end
            end
            
            SETUP: begin
                if (half_period_tick) begin
                    next_state = TRANSFER;
                end
            end
            
            TRANSFER: begin
                if (bit_counter >= data_bits_reg && spi_clk_tick) begin
                    next_state = HOLD;
                end
            end
            
            HOLD: begin
                if (half_period_tick) begin
                    next_state = DONE;
                end
            end
            
            DONE: begin
                next_state = IDLE;
            end
            
            default: next_state = IDLE;
        endcase
    end

    // Control signals and data handling
    always @(posedge CLK or posedge RST) begin
        if (RST) begin
            SPI_CS_N <= 1'b1;
            SPI_SCLK <= 1'b0;
            SPI_MOSI <= 1'b0;
            tx_shift_reg <= 16'd0;
            rx_shift_reg <= 16'd0;
            RX_DATA <= 16'd0;
            RX_DATA_VAL <= 1'b0;
            bit_counter <= 5'd0;
            sclk_enable <= 1'b0;
            shift_enable <= 1'b0;
            data_bits_reg <= 8'd8;
        end else begin
            case (state)
                IDLE: begin
                    SPI_CS_N <= 1'b1;
                    SPI_SCLK <= CPOL;  // Idle state based on CPOL
                    SPI_MOSI <= 1'b0;
                    RX_DATA_VAL <= 1'b0;
                    bit_counter <= 5'd0;
                    sclk_enable <= 1'b0;
                    shift_enable <= 1'b0;
                    
                    if (TX_DATA_VAL) begin
                        tx_shift_reg <= TX_DATA;
                        data_bits_reg <= SPI_DATA_BITS;
                    end
                end
                
                SETUP: begin
                    SPI_CS_N <= 1'b0;  // Assert CS
                    sclk_enable <= 1'b1;
                    
                    // For CPHA=0, setup first data bit
                    if (!CPHA) begin
                        if (SPI_DATA_BITS == 8'd16) begin
                            SPI_MOSI <= tx_shift_reg[15];
                        end else begin
                            SPI_MOSI <= tx_shift_reg[7];
                        end
                    end
                end
                
                TRANSFER: begin
                    SPI_CS_N <= 1'b0;
                    shift_enable <= 1'b1;
                    
                    if (half_period_tick) begin
                        SPI_SCLK <= ~SPI_SCLK;
                        
                        // Sample and shift based on CPHA
                        if (CPHA) begin
                            // CPHA=1: Change on leading edge, sample on trailing edge
                            if (SPI_SCLK == CPOL) begin
                                // Leading edge - change data
                                if (SPI_DATA_BITS == 8'd16) begin
                                    SPI_MOSI <= tx_shift_reg[15];
                                    tx_shift_reg <= {tx_shift_reg[14:0], 1'b0};
                                end else begin
                                    SPI_MOSI <= tx_shift_reg[7];
                                    tx_shift_reg <= {tx_shift_reg[6:0], 1'b0};
                                end
                            end else begin
                                // Trailing edge - sample data
                                if (SPI_DATA_BITS == 8'd16) begin
                                    rx_shift_reg <= {rx_shift_reg[14:0], SPI_MISO};
                                end else begin
                                    rx_shift_reg <= {rx_shift_reg[6:0], SPI_MISO};
                                end
                                bit_counter <= bit_counter + 1'b1;
                            end
                        end else begin
                            // CPHA=0: Sample on leading edge, change on trailing edge
                            if (SPI_SCLK != CPOL) begin
                                // Leading edge - sample data
                                if (SPI_DATA_BITS == 8'd16) begin
                                    rx_shift_reg <= {rx_shift_reg[14:0], SPI_MISO};
                                end else begin
                                    rx_shift_reg <= {rx_shift_reg[6:0], SPI_MISO};
                                end
                                bit_counter <= bit_counter + 1'b1;
                            end else begin
                                // Trailing edge - change data
                                if (SPI_DATA_BITS == 8'd16) begin
                                    SPI_MOSI <= tx_shift_reg[15];
                                    tx_shift_reg <= {tx_shift_reg[14:0], 1'b0};
                                end else begin
                                    SPI_MOSI <= tx_shift_reg[7];
                                    tx_shift_reg <= {tx_shift_reg[6:0], 1'b0};
                                end
                            end
                        end
                    end
                end
                
                HOLD: begin
                    SPI_CS_N <= 1'b0;
                    SPI_SCLK <= CPOL;  // Return to idle state
                    shift_enable <= 1'b0;
                end
                
                DONE: begin
                    SPI_CS_N <= 1'b1;  // Deassert CS
                    SPI_SCLK <= CPOL;
                    sclk_enable <= 1'b0;
                    
                    // Output received data
                    if (SPI_DATA_BITS == 8'd16) begin
                        RX_DATA <= rx_shift_reg;
                    end else begin
                        RX_DATA <= {8'd0, rx_shift_reg[7:0]};
                    end
                    RX_DATA_VAL <= 1'b1;
                end
                
                default: begin
                    SPI_CS_N <= 1'b1;
                    SPI_SCLK <= CPOL;
                    SPI_MOSI <= 1'b0;
                    sclk_enable <= 1'b0;
                end
            endcase
        end
    end

endmodule