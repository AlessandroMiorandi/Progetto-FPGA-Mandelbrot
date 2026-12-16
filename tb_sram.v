
`timescale 1ns / 1ps

module tb_sram;

    localparam CLK_PERIOD = 10;

    reg clock;
    reg reset;

    reg [17:0] addr_w;
    reg [4:0]  data;
    reg        req_w;

    reg [14:0] addr_r;
    reg        req_r;

    wire [39:0] q;
    wire ack_w;
    wire ack_r;


    sram dut (
        .clock  (clock),
        .reset  (reset),

        .addr_w (addr_w),
        .data   (data),
        .req_w  (req_w),

        .addr_r (addr_r),
        .req_r  (req_r),

        .q      (q),
        .ack_w  (ack_w),
        .ack_r  (ack_r)
    );


    initial begin
        clock = 1'b0;
        forever #(CLK_PERIOD/2) clock = ~clock;
    end

   initial begin
        reset = 0;
		  addr_w = 18'b00_0000_0000_0001_0000;
		  data = 5'b00000;
		  req_w = 1'b0;
		  addr_r = 15'b000_0000_0000_0010;
		  req_r = 1'b0;
        
        // Reset asincrono attivo alto
        #10 reset = 1;
        #10 reset = 0;

        // Scrivo su tutte le otto locazioni in 000_0000_0000_0010
        #5;
		  req_r = 1'b1;
        req_w = 1'b1;
		  
		  wait (ack_r == 1'b1);
		  req_r = 1'b0;
		  
		  wait (ack_w == 1'b1);
		  addr_w = 18'b00_0000_0000_0001_0001;
		  data = 5'b00001;
		  
		  wait (ack_w == 1'b1);
		  addr_w = 18'b00_0000_0000_0001_0010;
		  data = 5'b00010;
		  
		  wait (ack_w == 1'b1);
		  addr_w = 18'b00_0000_0000_0001_0011;
		  data = 5'b00011;
		  
		  wait (ack_w == 1'b1);
		  addr_w = 18'b00_0000_0000_0001_0100;
		  data = 5'b00100;
		  
		  wait (ack_w == 1'b1);
		  addr_w = 18'b00_0000_0000_0001_0101;
		  data = 5'b00101;
		  
		  wait (ack_w == 1'b1);
		  addr_w = 18'b00_0000_0000_0001_0110;
		  data = 5'b00110;
		  
		  wait (ack_w == 1'b1);
		  addr_w = 18'b00_0000_0000_0001_0111;
		  data = 5'b00111;
		  req_w = 1'b0;
		  req_r = 1'b1;
		  
    end


endmodule
