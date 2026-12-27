module mandelbrot_pipeline_2 (clk, reset, c_re, c_im, n_max, start, done, n, parity);
	
	input wire clk, reset, start;     //start = segnale da parte dello scheduler che indica che il nuovo c è pronto
	input wire signed [35:0] c_re;
	input wire signed [35:0] c_im;    //parte reale ed immaginaria di c (C2, 2.34)
	input wire [15:0] n_max;          //numero massimo di iterazioni prima di raggiungere la condizione di escape (non viene salvato internamente ma deve essere fornito durante tutto il calcolo dell'orbita)
	
	output reg done, parity;          //done = una delle due orbite ha raggiunto la condizione di escape, parity = dice quale delle due orbite ha raggiunto escape
	output reg [15:0] n;              //numero di iterazioni necesarie a raggiungere la condizione di escape

	
	// Definizione stati della MSF
	parameter S1=4'b0000, S2=4'b0001, S3=4'b0010, S4=4'b0011, S5=4'b0100, S6=4'b0101, 
		       idleS16=4'b0110, idleS34=4'b0111, startS16=4'b1000, startS34=4'b1001,
				 reset0=4'b1010, reset1=4'b1011, reset2=4'b1100, reset3=4'b1101, reset4=4'b1110;
	
	
	// Definizione dei nodi interni del modulo
	
	// Segnali di ingresso e uscita dei registri
	reg signed [35:0] c_re1_d, c_re1_q;  //C2, 2.34
	reg signed [35:0] c_re2_d, c_re2_q;  //C2, 2.34
	reg signed [35:0] c_im1_d, c_im1_q;  //C2, 2.34
	reg signed [35:0] c_im2_d, c_im2_q;  //C2, 2.34
	
	reg signed [35:0] R1_1_d, R1_1_q;  //C2, 2.34
	reg signed [35:0] R1_2_d, R1_2_q;  //C2, 2.34
	
   reg signed [35:0] R2_1_d, R2_1_q;  //C2, 4.32,   H*H
	reg signed [35:0] R2_2_d, R2_2_q;  //C2, -14.50, H*L
	reg signed [35:0] R2_3_d, R2_3_q;  //C2, -14.50, L*H
	reg        [35:0] R2_4_d, R2_4_q;  //    -32.68, L*L
	
	reg signed [35:0] R3_1_d, R3_1_q;  //C2, 4.32
	reg signed [35:0] R3_2_d, R3_2_q;  //C2, -14.50
	reg signed [36:0] R3_3_d, R3_3_q;  //C2, -13.50
	
	reg signed [35:0] R4_1_d, R4_1_q;  //C2, 4.32
	reg signed [37:0] R4_2_d, R4_2_q;  //C2, -12.50
	
	reg signed [37:0] R5_d, R5_q;      //C2, 4.34
	reg signed [37:0] R6_d, R6_q;      //C2, 4.34
	reg signed [37:0] R7_d, R7_q;      //C2, 4.34

	reg        [15:0] cont1_d, cont1_q;
	reg        [15:0] cont2_d, cont2_q;
	reg        [3:0]  st_d,   st_q;
	
	
	// Definizione di altri segnali utili alla logica combinatoria
	wire signed [37:0] x_next;         //C2, 4.34
	wire signed [37:0] y_next;         //C2, 4.34
	wire signed [17:0] in_mult_a_h, in_mult_b_h;
	wire        [17:0] in_mult_a_l, in_mult_b_l;
	wire signed [35:0] out_mult_hh, out_mult_hl, out_mult_lh;
	wire        [35:0] out_mult_ll;
	wire signed [35:0] c_re_curr;       //C2, 2.34
	wire signed [35:0] c_im_curr;       //C2, 2.34
	wire signed [37:0] xxyy;				//C2, 4.34
	

	// Definizione della logica combinatoria
	assign x_next = R7_q-R5_q;
	assign y_next = (R5_q<<1)+{c_im_curr[35], c_im_curr[35], c_im_curr};
	assign in_mult_a_h = (st_q==S2 || st_q==S5 || st_q==reset2) ? R1_2_q[35:18] : R1_1_q[35:18];
	assign in_mult_b_h = (st_q==S1 || st_q==S4 || st_q==reset1 || st_q==reset4 || st_q==startS16 || st_q==startS34) ? R1_1_q[35:18] : R1_2_q[35:18];
	assign in_mult_a_l = (st_q==S2 || st_q==S5 || st_q==reset2) ? R1_2_q[17:0] : R1_1_q[17:0];
	assign in_mult_b_l = (st_q==S1 || st_q==S4 || st_q==reset1 || st_q==reset4 || st_q==startS16 || st_q==startS34) ? R1_1_q[17:0] : R1_2_q[17:0];
	assign c_re_curr = (st_q==S2 || st_q==reset2) ? c_re2_q : c_re1_q;
	assign c_im_curr = (st_q==S4 || st_q==reset4 || st_q==startS34) ? c_im2_q : c_im1_q;
	assign xxyy = R5_q + R6_q;
	
	assign out_mult_hh = in_mult_a_h * in_mult_b_h;
	
	prod_sig_unsig mult_hl (
		 .dataa_0 (in_mult_a_h),
		 .datab_0 (in_mult_b_l),
		 .result  (out_mult_hl)
	);
	
	prod_sig_unsig mult_lh (
		 .dataa_0 (in_mult_b_h),
		 .datab_0 (in_mult_a_l),
		 .result  (out_mult_lh)
	);
	
	assign out_mult_ll = in_mult_a_l * in_mult_b_l;
	
	
	// Calcolo del nuovo stato della macchina
	always @ (*) begin
	
		c_re1_d=c_re1_q;
		c_re2_d=c_re2_q;
		c_im1_d=c_im1_q;
		c_im2_d=c_im2_q;
	
		R1_1_d=R1_1_q;
	   R1_2_d=R1_2_q;
	
		R2_1_d=out_mult_hh;
		R2_2_d=out_mult_hl; 
		R2_3_d=out_mult_lh; 
		R2_4_d=out_mult_ll; 
	
		R3_1_d=R2_1_q;
	   R3_2_d=R2_2_q;
	   R3_3_d={1'b0, R2_4_q >> 18}+{{1{R2_3_q[35]}}, R2_3_q};
	
		R4_1_d=R3_1_q; 
		R4_2_d={{2{R3_2_q[35]}}, R3_2_q}+{{1{R3_3_q[36]}}, R3_3_q};
	
		R5_d={R4_1_q, 1'b0, 1'b0}+(R4_2_q>>>16);
		R6_d=R5_q;
		R7_d=R5_q+c_re_curr;

		cont1_d=cont1_q;
		cont2_d=cont2_q;
		st_d=st_q;
	
	
		case (st_q)
		
			S1: begin					
				if ((y_next[37]!=y_next[36])||(y_next[36]!=y_next[35])) begin
					
					st_d = idleS16;
					R2_1_d=R2_1_q;  
					R2_2_d=R2_2_q; 
					R2_3_d=R2_3_q; 
					R2_4_d=R2_4_q;
					R3_1_d=R3_1_q;  
					R3_2_d=R3_2_q; 
					R3_3_d=R3_3_q;
					R4_1_d=R4_1_q;  
					R4_2_d=R4_2_q;
					
				end else begin
					
					st_d = S2;
					
				end
				
				R1_2_d = y_next[35:0];
				
			end
		
			S2: begin	
				st_d = S3;
				
			end
			
			S3: begin      
			   if ((xxyy[37]!=1'b0)||(xxyy[36]!=1'b0)||cont2_q==n_max) begin
				
					st_d = idleS34;
					
				end else begin
				
					cont2_d = cont2_q+1;
				   if ((x_next[37]!=x_next[36])||(x_next[36]!=x_next[35]))
						st_d = idleS34;
					else
						st_d = S4;
						
				end
				
				R1_1_d=x_next[35:0];

			end                 
			
			S4: begin	   	
				if ((y_next[37]!=y_next[36])||(y_next[36]!=y_next[35])) begin
					
					st_d = idleS34;
					R2_1_d=R2_1_q;  
					R2_2_d=R2_2_q; 
					R2_3_d=R2_3_q; 
					R2_4_d=R2_4_q;
					R3_1_d=R3_1_q;  
					R3_2_d=R3_2_q; 
					R3_3_d=R3_3_q;
					R4_1_d=R4_1_q;  
					R4_2_d=R4_2_q;
					
				end else begin
					
					st_d = S5;
					
				end
				
				R1_2_d = y_next[35:0];
				
			end
			
			S5: begin    
				st_d = S6;
			
			end
			
			S6: begin      
			   if ((xxyy[37]!=1'b0)||(xxyy[36]!=1'b0)||cont1_q==n_max) begin
				
					st_d = idleS16;
					
				end else begin
				
					cont1_d = cont1_q+1;
				   if ((x_next[37]!=x_next[36])||(x_next[36]!=x_next[35]))
						st_d = idleS16;
					else
						st_d = S1;
						
				end
				
				R1_1_d=x_next[35:0];

			end      
			
			idleS16: begin 
				if (start==1'b1) begin
					st_d = startS16;
					cont1_d=16'b00000000_00000000;
					
					R1_1_d=c_re;
					R1_2_d=c_im;
					
					c_re1_d=c_re;
					c_im1_d=c_im;
				end else begin
					st_d = idleS16;	
				end 
			
				R2_1_d=R2_1_q;  
				R2_2_d=R2_2_q; 
				R2_3_d=R2_3_q; 
				R2_4_d=R2_4_q;
				R3_1_d=R3_1_q;  
				R3_2_d=R3_2_q; 
				R3_3_d=R3_3_q;
				R4_1_d=R4_1_q;  
				R4_2_d=R4_2_q;
				
			end
			
			idleS34: begin 
				if (start==1'b1) begin
					st_d = startS34;
					cont2_d=16'b00000000_00000000;
					
					R1_1_d=c_re;
					R1_2_d=c_im;
					
					c_re2_d=c_re;
					c_im2_d=c_im;
				end else begin
					st_d = idleS34;	
				end 
			
				R2_1_d=R2_1_q;  
				R2_2_d=R2_2_q; 
				R2_3_d=R2_3_q; 
				R2_4_d=R2_4_q;
				R3_1_d=R3_1_q;  
				R3_2_d=R3_2_q; 
				R3_3_d=R3_3_q;
				R4_1_d=R4_1_q;  
				R4_2_d=R4_2_q;
				
			end
			
			startS16: begin					
				st_d = S2;	
				
			end
			
			startS34: begin					
				st_d = S5;	
				
			end
			
			reset0: begin 
				if (start==1'b1) begin
					st_d = reset1;
					cont1_d=16'b00000000_00000000;
					
					R1_1_d=c_re;
					R1_2_d=c_im;
					
					c_re1_d=c_re;
					c_im1_d=c_im;
				end else begin
					st_d = reset0;	
				end 
			
			end
			
			reset1: begin					
				st_d = reset2;
					
			end
			
			reset2: begin	
				st_d = reset3;
				
			end
			
			reset3: begin     
				if (start==1'b1) begin
					st_d = reset4;
					cont2_d=16'b00000000_00000000;
					
					R1_1_d=c_re;
					R1_2_d=c_im;
					
					c_re2_d=c_re;
					c_im2_d=c_im;
				end else begin
					st_d = reset3;
					R2_1_d=R2_1_q;  
					R2_2_d=R2_2_q; 
					R2_3_d=R2_3_q; 
					R2_4_d=R2_4_q;
					R3_1_d=R3_1_q;  
					R3_2_d=R3_2_q; 
					R3_3_d=R3_3_q;
				end 

			end              
			
			reset4: begin	   	
				st_d = S5;
					
			end
			
			default: begin
				st_d = reset0;
				
			end
			
		endcase
		
	end	
	
	
	// Definizione delle uscite in base allo stato
	always @ (*) begin
	 
		case (st_q)
				
			idleS16, reset0: begin
				done = 1'b1;
				n=cont1_q;
				parity = 1'b0;
			end
			
			idleS34, reset3: begin
				done = 1'b1;
				n=cont2_q;
				parity = 1'b1;
			end
			
			default: begin
				done = 1'b0;
				n=16'b0000000000000000;
				parity = 1'b0;
			end
			
		endcase
		
	end
	
	
	// Definizione dei d flip flop cor reset asincrono positivo
	always @(posedge clk or posedge reset) begin

		if (reset) begin
		
			c_re1_q <= 36'sd0;
			c_re2_q <= 36'sd0;
			c_im1_q <= 36'sd0;
			c_im2_q <= 36'sd0;

			R1_1_q <= 36'sd0;
			R1_2_q <= 36'sd0;

			R2_1_q <= 36'sd0;
			R2_2_q <= 36'sd0;
			R2_3_q <= 36'sd0;
			R2_4_q <= 36'd0;

			R3_1_q <= 36'sd0;
			R3_2_q <= 36'sd0;
			R3_3_q <= 37'sd0;

			R4_1_q <= 36'sd0;
			R4_2_q <= 38'sd0;

			R5_q <= 38'sd0;
			R6_q <= 38'sd0;
			R7_q <= 38'sd0;

			cont1_q <= 16'd0;
			cont2_q <= 16'd0;
			st_q <= reset0;

		end else begin

			c_re1_q <= c_re1_d;
			c_re2_q <= c_re2_d;
			c_im1_q <= c_im1_d;
			c_im2_q <= c_im2_d;

			R1_1_q <= R1_1_d;
			R1_2_q <= R1_2_d;

			R2_1_q <= R2_1_d;
			R2_2_q <= R2_2_d;
			R2_3_q <= R2_3_d;
			R2_4_q <= R2_4_d;

			R3_1_q <= R3_1_d;
			R3_2_q <= R3_2_d;
			R3_3_q <= R3_3_d;

			R4_1_q <= R4_1_d;
			R4_2_q <= R4_2_d;

			R5_q <= R5_d;
			R6_q <= R6_d;
			R7_q <= R7_d;

			cont1_q <= cont1_d;
			cont2_q <= cont2_d;
			st_q <= st_d;

		end

	end

endmodule
