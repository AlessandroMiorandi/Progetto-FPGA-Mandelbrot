/*
* Progetto di progettazione di sistemi digitali
*
* SRAM contenente indicatori sui numeri di iterazioni delle successioni di Mandelbrot
* dei pixel visualizzati sullo schermo.
*
* La memoria è sincrona e a una porta, e utilizza i blocchi M9K della scheda MAX1010M50,
* che offrono, al massimo, 182 kB di memoria: per ogni pixel si hanno dati rappresentati
* su 5 bit.
*/


module sram (clock, reset, addr_r, data, req_w, addr_w, req_r, q, ack_w, ack_r);
	input wire clock;
	input wire reset;              // attivo alto

	input wire [17:0] addr_w;      // definisce una locazione di memoria da 5 bit (corrispondente ad un pixel) in cui scrivere
	input wire [4:0] data;			  // cinque bit da scrivere nella locazione di memoria
	input wire req_w;              // se alto vuol dire che un nuovo pixel puo' essere scritto in memoria 

	input wire [14:0] addr_r;      // definisce una locazione di memoria da 40 bit (corrispondente ad otto pixel) che deve essere letta dal modulo VGA
	input wire req_r;              // se alto vuol dire che otto nuovi pixel devono essere letti dalla memoria (ha priorità maggiore rispetto a req_w) 

	output reg [39:0] q;           // risultato dell'ultima lettura (40 bit)
	output reg ack_w;              // diventa alto per un ciclo di clock per segnalare che la richiesta di scrittura e' stata accolta
	output reg ack_r;              // diventa alto per un ciclo di clock per segnalare che la richiesta di lettura e' stata accolta

	// Definizione stati della MSF
	parameter W1=3'b000, W2=3'b001, R1=3'b010, R2=3'b011, idle=3'b100;

	// Definizione dei nodi interni del modulo
	
	// Segnali di ingresso e uscita dei registri
	reg [17:0] addr_w_d, addr_w_q;
	reg [14:0] addr_r_d, addr_r_q;
	reg [4:0] data_d, data_q;  
	reg [39:0] q_d, q_q;
   reg [2:0] st_d, st_q;
	
   // Segnali interni
	wire [14:0] local_address;
	wire [7:0] local_data_0, local_data_1, local_data_2, local_data_3, local_data_4;
	reg local_wen, local_ren;
	wire [7:0] q0, q1, q2, q3, q4;
	wire [39:0] q04;
	reg [39:0] q04_w;
	
	
	// Definizione della logica combinatoria
	assign local_address = (st_q==W1 || st_q==W2) ? addr_w_q[17:3] : addr_r_q;
	assign q04 = {q4, q3, q2, q1, q0};
	
	always @(*) begin  // sostituisco in posizione corretta i bit che voglio sovrascrivere
		q04_w = q04;
		case (addr_w_q[2:0])

			3'd0: q04_w[4:0]   = data_q;
			3'd1: q04_w[9:5]   = data_q;
			3'd2: q04_w[14:10] = data_q;
			3'd3: q04_w[19:15] = data_q;
			3'd4: q04_w[24:20] = data_q;
			3'd5: q04_w[29:25] = data_q;
			3'd6: q04_w[34:30] = data_q;
			3'd7: q04_w[39:35] = data_q;
			default: q04_w = q04;

		endcase
	end
	 
	assign local_data_0 = q04_w[7:0];
	assign local_data_1 = q04_w[15:8];
	assign local_data_2 = q04_w[23:16];
	assign local_data_3 = q04_w[31:24];
	assign local_data_4 = q04_w[39:32];
	
	
	// Istanziazione della memoria
	// Primo blocco
	ram32k ram0 (
		.aclr   (reset),
		.address(local_address),
		.clock  (clock),
		.data   (local_data_0),
		.rden   (local_ren),
		.wren   (local_wen),
		.q      (q0)
	);

	// Secondo blocco
	ram32k ram1 (
		.aclr   (reset),
		.address(local_address),
		.clock  (clock),
		.data   (local_data_1),
		.rden   (local_ren),
		.wren   (local_wen),
		.q      (q1)
	);

	// Terzo blocco
	ram32k ram2 (
		.aclr   (reset),
		.address(local_address),
		.clock  (clock),
		.data   (local_data_2),
		.rden   (local_ren),
		.wren   (local_wen),
		.q      (q2)
	);

	// Quarto blocco
	ram32k ram3 (
		.aclr   (reset),
		.address(local_address),
		.clock  (clock),
		.data   (local_data_3),
		.rden   (local_ren),
		.wren   (local_wen),
		.q      (q3)
	);

	// Quinto blocco
	ram32k ram4 (
		.aclr   (reset),
		.address(local_address),
		.clock  (clock),
		.data   (local_data_4),
		.rden   (local_ren),
		.wren   (local_wen),
		.q      (q4)
	);

	
	// Calcolo del nuovo stato della macchina
	always @ (*) begin
	
		addr_w_d = addr_w;
		addr_r_d = addr_r;
		data_d = data;  
		q_d = q_q;
		local_wen = 1'b0;
		local_ren = 1'b0;
		st_d = st_q;
	
		case (st_q)
		
			idle: begin
			
				if (req_r==1'b1)
					st_d = R1;
				else if (req_w==1'b1)
					st_d = W1;
				else
					st_d = idle;
			
			end
		
			W1: begin					
				
				st_d = W2;
				addr_w_d = addr_w_q;
				data_d = data_q;  
				local_ren = 1'b1;
				
			end
		
			W2: begin					
				
				st_d = idle; 
				local_wen = 1'b1;
				
			end
		
			R1: begin					
				
				st_d = R2; 
				local_ren = 1'b1;
				
			end
			
			R2: begin					
				
				st_d = idle;   
				q_d = q04;
						
			end
			
		endcase
		
	end	
	
	
	// Definizione delle uscite in base allo stato
	always @ (*) begin

		q = q_q;
	
		ack_w = 1'b0;
		ack_r = 1'b0;
	 
		case (st_q)
				
			W1: begin
				ack_w = 1'b1;
			end
			
			R1: begin
				ack_r = 1'b1;
			end
			
		endcase
		
	end
	
	
	
   // Definizione dei d flip flop cor reset asincrono positivo
	always @(posedge clock or posedge reset) begin

		if (reset) begin
		
			addr_w_q <= 18'd0;
			addr_r_q <= 15'd0;
			data_q <= 5'd0;  
			q_q <= 40'd0;
			st_q <= idle;

		end else begin

			addr_w_q <= addr_w_d;
			addr_r_q <= addr_r_d;
			data_q <= data_d;  
			q_q <= q_d;
			st_q <= st_d;

		end

	end

endmodule
