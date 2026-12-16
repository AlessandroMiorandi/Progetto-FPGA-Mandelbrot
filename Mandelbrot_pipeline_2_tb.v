
`timescale 1ns/1ps

module mandelbrot_pipeline_2_tb;

    reg clk;
    reg reset;
    reg start;
    reg signed [35:0] c_re;
    reg signed [35:0] c_im;
    reg [15:0] n_max;

    wire done;
    wire parity;
    wire [15:0] n;

    mandelbrot_pipeline_2 dut (
        .clk(clk),
        .reset(reset),
        .start(start),
        .c_re(c_re),
        .c_im(c_im),
        .n_max(n_max),
        .done(done),
        .n(n),
        .parity(parity)
    );

    // Clock period: 10 ns
    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        reset = 0;
        start = 0;
        c_re = 0;
        c_im = 0;
        n_max = 16'd128;

        // Reset asincrono attivo alto
        #10 reset = 1;
        #10 reset = 0;

        // Primo punto da elaborare
        #0;
        c_re = -36'sd17179869184;
        c_im = 36'sd0;
        start = 1;

        #10 start = 0;

		  #30;
        c_re = -36'sd8589934592;
        c_im = 36'sd0;
        start = 1;
			
		  #10 start = 0;		  
				
        #7900;
		  c_re = -36'sd0;
        c_im = 36'sd17179869184;
        start = 1;
		  
		  #10 start = 0;	
		  
		  #100;
		  c_re = 36'sd0;
        c_im = -36'sd12884901888;
        start = 1;
		  
		  #10 start = 0;	
		  
    end

endmodule
