
// FILE DI TEST USATO PER TESTARE SRAM E VGA!!!



module SRAM_writer (
    input wire clock,
    input wire reset,

    input wire ack_w,

    output wire req_w,
    output reg [17:0] addr_w,
    output wire [4:0] data
);

    localparam LAST_ADDR = 18'd245759;

    // Somma delle coordinate del pixel
    wire [9:0] coord_sum;
	 
	 wire [18:0] cont_d;
	 reg [18:0] cont_q;
	 wire [4:0] shift_d;
	 reg [4:0] shift_q;

    assign coord_sum =
        {1'b0, addr_w[8:0]} +
        {1'b0, addr_w[17:9]};
		  
	 assign cont_d = (cont_q==19'd390624) ? 19'd0 : cont_q+1;
	 assign shift_d = shift_q+1;

    // Formula:
    // ((addr_w[8:0] + addr_w[17:9]) >> 1) % 32

    assign data = coord_sum[9:4];

    // Richiesta di scrittura sempre attiva
    assign req_w = 1'b1;
	 
	 

    // Incremento dell'indirizzo solo dopo ack_w
    always @(posedge clock or posedge reset) begin

        if (reset) begin
            addr_w <= 18'd0;
				cont_q <= 19'd0;
				shift_q <= 5'd0;
        end
        else begin
				
				cont_q <= cont_d;
				
				if (cont_q == 19'd0)
					shift_q <= shift_d;
				
				if (ack_w) begin

					if (addr_w == LAST_ADDR)
						 addr_w <= 18'd0;
					else
						 addr_w <= addr_w + 18'd1;
						 
				end

        end

    end

endmodule
