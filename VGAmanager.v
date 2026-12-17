module VGAmanager (clock, reset, q_sram, addr_sram, req_sram, VGA_R, VGA_G, VGA_B, VGA_HS, VGA_VS);
	
	input wire clock;
	input wire reset;              // attivo alto
	
	input wire [39:0] q_sram;      // uscita della sram
	input wire ack_sram;           // ack dalla sram  
	
	output wire [14:0] addr_sram; // definisce una locazione di memoria da 40 bit (corrispondente ad otto pixel) che deve essere letta
	output reg req_sram;          // se alto vuol dire che otto nuovi pixel devono essere letti dalla memoria
	
	output reg VGA_R[3:0]; //PIN_Y1, PIN_Y2, PIN_V1, PIN_AA1
   output reg VGA_G[3:0]; //PIN_R1, PIN_R2, PIN_T2, PIN_W1
   output reg VGA_B[3:0]; //PIN_N2, PIN_P4, PIN_T1, PIN_P1
	output reg VGA_HS, VGA_VS; //PIN_N3, PIN_N1

	// Definizione stati della MSF
	parameter idle=4'b0000, idle1=4'b0001, idle2=4'b0010, R11=4'b0011, R12=4'b0100, R13=4'b0101, R21=4'b0110, R22=4'b0111, R23=4'b1000;

	// Definizione dei nodi interni del modulo
	
	// Segnali di ingresso e uscita dei registri
	reg [11:0] contH_d, contH_q;
	reg [9:0] contV_d, contV_q;
	reg [14:0] addr_sram_d, addr_sram_q;
	reg [39:0] buff1_d, buff1_q;
	reg [39:0] buff2_d, buff2_q;
	reg [3:0] st_d, st_q;
	
	// Definizione della logica combinatoria
	reg [4:0] pixel;
	assign addr_sram = addr_sram_q;
	
	always @ (*) begin
	
		case (contH_q[5:2])
		
			4'b0000: pixel = buff1_q[4:0];
			4'b0001: pixel = buff1_q[9:5];
			4'b0010: pixel = buff1_q[14:10];
			4'b0011: pixel = buff1_q[19:15];
			4'b0100: pixel = buff1_q[24:20];
			4'b0101: pixel = buff1_q[29:25];
			4'b0110: pixel = buff1_q[34:30];
			4'b0111: pixel = buff1_q[39:35];
			4'b1000: pixel = buff2_q[4:0];
			4'b1001: pixel = buff2_q[9:5];
			4'b1010: pixel = buff2_q[14:10];
			4'b1011: pixel = buff2_q[19:15];
			4'b1100: pixel = buff2_q[24:20];
			4'b1101: pixel = buff2_q[29:25];
			4'b1110: pixel = buff2_q[34:30];
			4'b1111: pixel = buff2_q[39:35];
		
		endcase
	
	end	
	
	
	// Calcolo del nuovo stato della macchina
	always @ (*) begin
	
		contH_d = (contH_q<3199) ? contH_q+1 : 12'd0;
		contV_d = (contH_q<3199) ? contV_q : ( (contV_q<524) ? contV_q+1 : 10'd0 );
		addr_sram_d = addr_sram_q;
		buff1_d = buff1_q;
		buff2_d = buff2_q;
		req_sram = 1'b0;
		st_d = st_q;
	
		case (st_q)
		
			idle: begin
			
				if (contV_q<10'd35 || contV_q>10'd514)
					st_d = idle;
				else if (contH_q<12'd831 || contH_q>12'd2878)
					st_d = idle;
				else
					st_d = R21;
			
			end
			
			idle1: begin
			
				if (contH_q[4:0]==5'b11111)
					st_d = R11;
					req_sram = 1'b1;
				else 
					st_d = idle1;
				
			end
			
			idle2: begin
			
				if (contH_q>12'd2878)
				   st_d = idle;
				else if (contH_q[4:0]==5'b11111) begin
					st_d = R21;
					req_sram = 1'b1;
				end else
					st_d = idle2;

			end
			
			R11: begin
			
				req_sram = 1'b1;
			
				if (ack_sram==1'b1 || contH_q[4:0]==5'b11101) begin
					st_d = R12;
					req_sram = 1'b0;
					addr_sram_d = (addr_sram_q==15'd30719) ? 15'd0 : addr_sram_q + 1;
				end else 
					st_d = R11;
					
			end
			
			R12: begin
			
				st_d = R13;
					
			end
			
			R13: begin
			
				buff1_d = q_sram;
			
				if (contH_q>12'd2878)
				   st_d = idle;
				else if (contH_q[4:0]==5'b11111) begin
					st_d = R21;
					req_sram = 1'b1;
				end else
					st_d = idle2;
					
			end
			
			R21: begin
			
				req_sram = 1'b1;
			
				if (ack_sram==1'b1 || contH_q[4:0]==5'b11101) begin
					st_d = R22;
					req_sram = 1'b0;
					addr_sram_d = (addr_sram_q==15'd30719) ? 15'd0 : addr_sram_q + 1;
				end else 
					st_d = R21;
					
			end
			
			R22: begin
			
				st_d = R23;
					
			end
			
			R23: begin
			
				buff2_d = q_sram;
			
				if (contH_q>12'd2878)
				   st_d = idle;
				else if (contH_q[4:0]==5'b11111) begin
					st_d = R11;
					req_sram = 1'b1;
				end else
					st_d = idle1;
					
			end
			
		endcase
		
	end	
	
	
	// Definizione delle uscite in base allo stato
	always @ (*) begin

		VGA_R = 4'b0000;
		VGA_G = 4'b0000;
		VGA_B = 4'b0000;
		VGA_HS = 1'b1;
		VGA_VS = 1'b1;
	 
    	case (st_q)
				
			idle: begin
			
				if (contH_q < 12'd96)
					VGA_HS = 1'b0;
				if (contV_q < 10'd2)
					VGA_VS = 1'b0;
					
			end
			
			idle1, idle2, R11, R12, R13, R21, R22, R23: begin
				
				case (pixel)
				
					5'b00000: begin
						VGA_R = 4'd0;
						VGA_G = 4'd0;
						VGA_B = 4'd6;
					end
					5'b00001: begin
						VGA_R = 4'd0;
						VGA_G = 4'd0;
						VGA_B = 4'd9;
					end
					5'b00010: begin
						VGA_R = 4'd0;
						VGA_G = 4'd0;
						VGA_B = 4'd12;
					end
					5'b00011: begin
						VGA_R = 4'd0;
						VGA_G = 4'd0;
						VGA_B = 4'd15;
					end
					
					5'b00100: begin
						VGA_R = 4'd0;
						VGA_G = 4'd3;
						VGA_B = 4'd15;
					end
					5'b00101: begin
						VGA_R = 4'd0;
						VGA_G = 4'd6;
						VGA_B = 4'd15;
					end
					5'b00110: begin
						VGA_R = 4'd0;
						VGA_G = 4'd9;
						VGA_B = 4'd15;
					end
					5'b00111: begin
						VGA_R = 4'd0;
						VGA_G = 4'd12;
						VGA_B = 4'd15;
					end
					
					5'b01000: begin
						VGA_R = 4'd0;
						VGA_G = 4'd15;
						VGA_B = 4'd15;
					end
					5'b01001: begin
						VGA_R = 4'd0;
						VGA_G = 4'd15;
						VGA_B = 4'd12;
					end
					5'b01010: begin
						VGA_R = 4'd0;
						VGA_G = 4'd15;
						VGA_B = 4'd9;
					end
					5'b01011: begin
						VGA_R = 4'd0;
						VGA_G = 4'd15;
						VGA_B = 4'd6;
					end
					
					5'b01100: begin
						VGA_R = 4'd0;
						VGA_G = 4'd15;
						VGA_B = 4'd3;
					end
					5'b01101: begin
						VGA_R = 4'd0;
						VGA_G = 4'd15;
						VGA_B = 4'd0;
					end
					5'b01110: begin
						VGA_R = 4'd3;
						VGA_G = 4'd15;
						VGA_B = 4'd0;
					end
					5'b01111: begin
						VGA_R = 4'd6;
						VGA_G = 4'd15;
						VGA_B = 4'd0;
					end
					
					5'b10000: begin
						VGA_R = 4'd9;
						VGA_G = 4'd15;
						VGA_B = 4'd0;
					end
					5'b10001: begin
						VGA_R = 4'd12;
						VGA_G = 4'd15;
						VGA_B = 4'd0;
					end
					5'b10010: begin
						VGA_R = 4'd15;
						VGA_G = 4'd15;
						VGA_B = 4'd0;
					end
					5'b10011: begin
						VGA_R = 4'd15;
						VGA_G = 4'd12;
						VGA_B = 4'd0;
					end
					
					5'b10100: begin
						VGA_R = 4'd15;
						VGA_G = 4'd9;
						VGA_B = 4'd0;
					end
					5'b10101: begin
						VGA_R = 4'd15;
						VGA_G = 4'd6;
						VGA_B = 4'd0;
					end
					5'b10110: begin
						VGA_R = 4'd15;
						VGA_G = 4'd3;
						VGA_B = 4'd0;
					end
					5'b10111: begin
						VGA_R = 4'd15;
						VGA_G = 4'd0;
						VGA_B = 4'd0;
					end
					
					5'b11000: begin
						VGA_R = 4'd13;
						VGA_G = 4'd0;
						VGA_B = 4'd1;
					end
					5'b11001: begin
						VGA_R = 4'd11;
						VGA_G = 4'd0;
						VGA_B = 4'd1;
					end
					5'b11010: begin
						VGA_R = 4'd9;
						VGA_G = 4'd0;
						VGA_B = 4'd2;
					end
					5'b11011: begin
						VGA_R = 4'd7;
						VGA_G = 4'd0;
						VGA_B = 4'd3;
					end
					
					5'b11100: begin
						VGA_R = 4'd5;
						VGA_G = 4'd0;
						VGA_B = 4'd3;
					end
					5'b11101: begin
						VGA_R = 4'd3;
						VGA_G = 4'd0;
						VGA_B = 4'd4;
					end
					5'b11110: begin
						VGA_R = 4'd1;
						VGA_G = 4'd0;
						VGA_B = 4'd4;
					end
					5'b11111: begin
						VGA_R = 4'd0;
						VGA_G = 4'd0;
						VGA_B = 4'd0;
					end
				
				endcase
				
			end
			
		endcase
		
	end
	
	
	
   // Definizione dei d flip flop con reset asincrono positivo
	always @(posedge clock or posedge reset) begin

		if (reset) begin
			
			contH_q <= 12'd0;
			contV_q <= 10'd0;
			addr_sram_q <= 15'd0;
			buff1_q <= 40'd0;
			buff2_q <= 40'd0;
			st_q <= idle;

		end else begin

			contH_q <= contH_d;
			contV_q <= contV_d;
			addr_sram_q <= addr_sram_d;
			buff1_q <= buff1_d;
			buff2_q <= buff2_d;
			st_q <= st_d;

		end

	end

endmodule
