/*
* Progetto di Progettazione di sistemi digitali
*
* Visualizzatore del frattale di Mandelbrot
*
* Alessandro Miorandi e Michele Agosti
*
* A.a. 2026/2027
*
* Modulo di acquisizione delle impostazioni dall'utente
* Il calcolatore interagisce con l'esterno utilizzando i dieci interruttori e i due
* pulsanti presenti sulla scheda DE10 Lite.
*
* Gli interruttori hanno queste funzioni:
* - SW9-SW6 -> spostamento del centro della sezione rappresentata rispettivamente in
*		alto, in basso, a destra e a sinistra di un quarto dell'estensione del video
*		nella corrispondente direzione,
* - SW5-SW4 -> rispettivamente, ingrandimento o rimpicciolimento di un fattore 2
*		della scala usata per la rappresentazione,
* - SW3-SW2 -> rispettivamente, aumento o diminuzione di un fattore 2 del massimo
*		numero di punti della successione di Mandelbrot calcolabili per ciascun pixel,
* - SW1-SW0 -> duplicazione o dimezzamento del numero di volte per cui la gamma dei
* 		colori usata viene replicata nell'insieme dei possibili indici a cui le succes-
*		sioni dei pixel raggiungono il valore di soglia prefissato, cioè 2;
*	gli interruttori, quando alzati, danno un valore logico 1.
* 
* Per il pulsante, invece, si ha quanto segue:
* - KEY0 -> applicazione delle impostazioni specificate attraverso gli interruttori;
*		il pulsante, quando premuto, dà un valore logico 0.
*
* La macchina è definita secondo il modello di Mealy sincrono.
*/

module	user_interface(clk, rst, SW[9:0], KEY[0], centre_re, centre_im, zoom, n_max,
								log_n_max, log_n_col);
								
input	wire	clk, rst;					// Reset attivo basso e asincrono
input wire [9:0]	SW;
input	wire [1:0]	KEY;					// Applicazione delle impostazioni
	
output wire signed [35:0]	centre_re;			// Parte reale del centro corrente
output wire signed [35:0]	centre_im;			// Parte immaginaria del centro coorente
output wire [4:0] 	zoom;							// log2 dell'ingrandimento corrente (fino a 2^27)
output wire [15:0]	n_max;						// Numero massimo corrente delle iterazioni
output wire [3:0]		log_n_max;					// log2(n_max + 1) - 1
output wire [3:0] 	log_n_col;					// log2 del numero ripetizioni della gamma cromatica (fino a 2^11)


// Segnali dei sincronizzatori dei dati d'ingresso al sistema
// I segnali "int" sono in uscita dal primo registro sincronizzatore, quelli
// "synch" dal secondo, e sono quelli utilizzabili dalla rete.
reg [3:0]	sw_pos_int;
reg [1:0]	sw_zoom_int;
reg [1:0]	sw_n_max_int;
reg [1:0]	sw_col_int;
reg	key0_int;
reg [3:0]	sw_pos_synch;
reg [1:0]	sw_zoom_synch;
reg [1:0]	sw_n_max_synch;
reg [1:0]	sw_col_synch;
reg	key0_synch;

// Stati della macchina a stati finiti
parameter [2:0]	RESET = 3'b000;
// Attesa della pressione del pulsante
parameter [2:0]	WAIT_FOR_PRESS = 3'b011;
// Attesa del rilascio del pulsante e applicazione delle impostazioni richieste
parameter [2:0]	WAIT_FOR_RELEASE = 3'b101;
reg [2:0]	curr_st;			// Stato corrente
reg [2:0]	next_st;			// Stato aggiornato

// Variabili in ingresso e in uscita ai flip-flop d'uscita
reg signed [35:0]	centre_re_d;
reg signed [35:0]	centre_re_q;
reg signed [35:0]	centre_im_d;
reg signed [35:0]	centre_im_q;
reg [4:0]	zoom_d;
reg [4:0]	zoom_q;
reg [15:0]	n_max_d;
reg [15:0]	n_max_q;
reg [3:0]	log_n_max_d;
reg [3:0]	log_n_max_q;
reg [3:0]	log_n_col_d;
reg [3:0]	log_n_col_q;

// Vettore contentente (11 >> zoom_d) per valutare la fattibilità di uno spostamento
// del centro dell'immagine (le coordinate risultanti non devono uscire da [-2,2)):
// basta sommare/sottrarre displacement_d alle coordinate.
// Di fatto, il numero è non negativo e nel formato [2.27]; per consentire il suo uso
// nelle operazioni matematiche in Verilog, lo tratto in C2 [2.27], sapendo che il bit
// che dà informazioni sul segno è matematicamente utile quando il numero è minore di 2,
// mentre è inutile se esso è 3.
reg signed [28:0]	displacement_d;	// C2 [2.27]
reg signed [28:0]	displacement_q;
// Vettore contenente (01 >> zoom_d) e corrispondente all'entità dello spostamento che,
// eventualmente, una coordinata del centro deve subire
reg signed [28:0]	offset_d;			// C2 [2.27]
reg signed [28:0] offset_q;
// C2, [2.27]; i 29 bit più significativi di centre_re_q (non servono bit di estensione
// per la somma)
wire signed [28:0]	centre_re_cut;
// C2, [2.27]; i 29 bit più significativi di centre_im_q (identico a sopra)
wire signed [28:0]	centre_im_cut;

wire signed [28:0]	sum_displ_im;		// C2, [2.27]; risultato della somma di verifica per la parte immaginaria
reg signed [28:0]		add_displ_im;		// C2, [2.27]; addendo per la somma di verifica per la parte immaginaria
wire signed [35:0]	sum_offs_im;		// C2, [2.34]; risultato per l'aggiornamento della parte immaginaria
reg signed [35:0]		add_offs_im;		// C2, [2.34]; addendo per l'aggiornamento della parte immaginaria

wire signed [28:0]	sum_displ_re;		// C2, [2.27]; risultato della somma di verifica per la parte reale
reg signed [28:0]		add_displ_re;		// C2, [2.27]; addendo per la somma di verifica per la parte reale
wire signed [35:0]	sum_offs_re;		// C2, [2.34];	risultato per l'aggiornamento della parte reale
reg signed [35:0]		add_offs_re;		// C2, [2.34]; addendo per l'aggiornamento della parte reale

wire signed [28:0]	opp_add_im;			// C2, [2.27]; variabile d'appoggio per il calcolo di -add_offs_im
wire signed [28:0]	opp_add_re;			// C2, [2.27]; variabile d'appoggio per il calcolo di -add_offs_re

wire overflow_im;			// Indice dell'essere della somma di verifica dell'ordinata >= 2 o < -2
wire overflow_re;			// Indice dell'essere della somma di verifica dell'ascissa >= 2 o < -2

	// Sincronizzatori dei dati acquisiti attraverso gli interruttori e il pulsante
	always @ (posedge clk, negedge rst)		
		if (rst == 1'b0)			// Reset asincrono
			begin
				sw_pos_int = 4'b0000;
				sw_pos_synch = 4'b0000;
				sw_zoom_int = 2'b00;
				sw_zoom_synch = 2'b00;
				sw_n_max_int = 2'b00;
				sw_n_max_synch = 2'b00;
				sw_col_int = 2'b00;
				sw_col_synch = 2'b00;
				key0_int = 1'b1;				// Pulsante attivo basso
				key0_synch = 1'b1;
			end
		else
			begin
				sw_pos_int <= SW[9:6];				// Traslazione del centro dello schermo
				sw_pos_synch <= sw_pos_int;
				sw_zoom_int <= SW[5:4];				// Ingrandimento e rimpicciolimento
				sw_zoom_synch <= sw_zoom_int;
				sw_n_max_int <= SW[3:2];			// Raddoppiamento e dimezzamento numero iterazioni
				sw_n_max_synch <= sw_n_max_int;
				sw_col_int <= SW[1:0];				// Raddoppiamento e dimezzamento ripetizione colori
				sw_col_synch <= sw_col_int;
				key0_int <= KEY[0];					// Applicazione delle impostazioni
				key0_synch <= key0_int;
			end
	
	// Calcolo dello stato aggiornato della macchina
	always @ (key0_synch, curr_st) begin		
		case (curr_st)
			RESET:
				next_st = WAIT_FOR_PRESS;
			WAIT_FOR_PRESS:		// Pulsante attivo basso
				next_st = (key0_synch == 1'b0) ? WAIT_FOR_RELEASE : curr_st;
			WAIT_FOR_RELEASE:
				next_st = (key0_synch == 1'b1) ? WAIT_FOR_PRESS : curr_st;
			default:			// Caso di errore nella variabile di stato
				next_st = RESET;
		endcase
	end
	
	// Aggiornamento dello stato della rete
	always @ (posedge clk, negedge rst)
		if (rst == 1'b0)		// Reset asincrono
			curr_st = RESET;
		else
			curr_st <= next_st;
	
	// Rete combinatoria d'uscita della rete
	assign centre_re_cut = centre_re_q[35:7];
	assign centre_im_cut = centre_im_q[35:7];
	assign sum_displ_im = centre_im_cut + add_displ_im;
	assign sum_offs_im = centre_im_q + add_offs_im;
	assign sum_displ_re = centre_re_cut + add_displ_re;
	assign sum_offs_re = centre_re_q + add_offs_re;
	// C'è overflow se zoom_d = 0 (offset_d = 1) oppure se il risultato della somma ha 
	// segno diverso dalla coordinata addenda
	assign overflow_im = (offset_d[27] == 1'b1) | (sum_displ_im[28] == centre_im_cut[28]);
	assign overflow_re = (offset_d[27] == 1'b1) | (sum_displ_re[28] == centre_re_cut[28]);
	assign opp_add_im = -add_offs_im[35:7];
	assign opp_add_re = -add_offs_re[35:7];
	
	always @ (*) begin
		// Pre-assegnamento dei segnali d'uscita
		zoom_d = zoom_q;
		n_max_d = n_max_q;
		log_n_max_d = log_n_max_q;
		log_n_col_d = log_n_col_q;
		displacement_d = displacement_q;
		offset_d = offset_q;
		
		case ({sw_pos_synch[3], sw_pos_synch[2]})
			2'b00, 2'b11:		// Switch in uguale stato
				begin
					add_displ_im = {29{1'b0}};
					add_offs_im = {36{1'b0}};
				end
			2'b01:			// Spostamento in basso
				begin
					add_displ_im = -displacement_d;
					add_offs_im = {-offset_d, {7{1'b0}}};
				end
			2'b10:			// Spostamento in alto
				begin
					add_displ_im = displacement_d;
					add_offs_im = {offset_d, {7{1'b0}}};
				end
		endcase
		
		case ({sw_pos_synch[1], sw_pos_synch[0]})
			2'b00, 2'b11:		// Switch nello stesso stato
				begin
					add_displ_re = {29{1'b0}};
					add_offs_re = {36{1'b0}};
				end
			2'b01:			// Spostamento a sinistra
				begin
					add_displ_re = -displacement_d;
					add_offs_re = {-offset_d, {7{1'b0}}};
				end
			2'b10:			// Spostamento a destra
				begin
					add_displ_re = displacement_d;
					add_offs_re = {offset_d, {7{1'b0}}};
				end
		endcase
		
		// Calcolo dei segnali d'uscita rispetto allo stato e a quelli d'ingresso
		case (curr_st)
			RESET:
				begin
					centre_re_d = {36{1'b0}};
					centre_im_d = {36{1'b0}};
					zoom_d = 5'b00000;
					n_max_d = {{8{1'b0}}, {8{1'b1}}};			// 2^8 - 1
					log_n_max_d = 4'b0111;							// log2(n_max_d + 1) - 1
					log_n_col_d = 4'b0011;							// log2(floor((n_max_d - 1) / 31))
					displacement_d = {2'b11, {27{1'b0}}};		// 11 * 2^zoom_d, [2.27]
					offset_d = {2'b01, {27{1'b0}}};				// 01 * 2^zoom_d, [2.27]
				end
				
			WAIT_FOR_PRESS:
				begin
					centre_re_d = centre_re_q;
					centre_im_d = centre_im_q;
					zoom_d = zoom_q;
					n_max_d = n_max_q;
					log_n_max_d = log_n_max_q;
					log_n_col_d = log_n_col_q;
					displacement_d = displacement_q;
					offset_d = offset_q;
				end
				
			WAIT_FOR_RELEASE:
				begin
					// Considerazione dello zoom
					// Switch alzati, offset max e offset min
					case ({sw_zoom_synch[1], sw_zoom_synch[0], offset_d[27], offset_d[0]})
						4'b0100, 4'b0101:				// Rimpicciolimento di un fattore 2 (offset < offset max)
							begin
								zoom_d = zoom_q - 5'b00001;
								displacement_d = displacement_q << 1;
								offset_d = offset_q << 1;
							end
						4'b1000, 4'b1010:				// Ingrandimento di un fattore 2 (offset > offset min)
							begin
								zoom_d = zoom_q + 5'b00001;
								displacement_d = displacement_q >> 1;		// Traslazione logica (numero unsigned [2.27]
								offset_d = offset_q >> 1;
							end
						default:					// Sia interruttori in uguale stato sia cambio di scala impossibile
							begin
								zoom_d = zoom_q;
								displacement_d = displacement_q;
								offset_d = offset_q;
							end
					endcase
				
					// Considerazione dell'ordinata del centro
					case ({sw_pos_synch[3], sw_pos_synch[2]})		// Primi due multiplexer
						2'b00, 2'b11:
							begin
								add_displ_im = {29{1'b0}};
								add_offs_im = {36{1'b0}};
							end
						2'b01:			// Spostamento in basso
							begin
								add_displ_im = -displacement_d;
								add_offs_im = {-offset_d, {7{1'b0}}};
							end
						2'b10:			// Spostamento in alto
							begin
								add_displ_im = displacement_d;
								add_offs_im = {offset_d, {7{1'b0}}};
							end
					endcase
					
					case ({overflow_im, sw_pos_synch[3]})			// Terzo multiplexer
						2'b00, 2'b01:		// Assenza di overflow
							centre_im_d = sum_offs_im;
						2'b10:			// Spostamento in basso; -(offset_d << 1)
							centre_im_d = {opp_add_im[27:0], 8'b0000_0000};
						2'b11:			// Spostamento in alto; (offset_d << 1)
							centre_im_d = {add_offs_im[35:8], 8'b0000_0000};
					endcase
							

					// Considerazione dell'ascissa del centro
					case ({sw_pos_synch[1], sw_pos_synch[0]})		// Primi due multiplexer
						2'b00, 2'b11:		// Interruttori nello stesso stato
							begin
								add_displ_re = {29{1'b0}};
								add_offs_re = {36{1'b0}};
							end
						2'b01:			// Spostamento a sinistra
							begin
								add_displ_re = -displacement_d;
								add_offs_re = {-offset_d, {7{1'b0}}};
							end
						2'b10:			// Spostamento a destra
							begin
								add_displ_re = displacement_d;
								add_offs_re = {offset_d, {7{1'b0}}};
							end
					endcase
					
					case ({overflow_re, sw_pos_synch[1]})		// Terzo multiplexer
						2'b00, 2'b01:	// Overflow
							centre_re_d = sum_offs_re;
						2'b10:		// Spostamento a sinistra; -(offset_d << 1)
							centre_re_d = {opp_add_re[27:0], 8'b0000_0000};
						2'b11:		// Spostamento a destra; (offset_d << 1)
							centre_re_d = {add_offs_re[35:8], 8'b0000_0000};
					endcase


					// Considerazione del massimo numero di iterazioni
					case ({sw_n_max_synch[1], sw_n_max_synch[0], 
						log_n_max_q[3] & log_n_max_q[2] & log_n_max_q[1] & log_n_max_q[0],
						~(log_n_max_q[3] | log_n_max_q[2] | log_n_max_q[1] | log_n_max_q[0])})
						4'b0100, 4'b0110:		// Dimezzamento del valore
							begin
								n_max_d = n_max_q >> 1;
								log_n_max_d = log_n_max_q - 4'b0001;
							end
						4'b1000, 4'b1001:		// Raddoppiamento del valore
							begin
								n_max_d = {n_max_q[14:0], 1'b1};
								log_n_max_d = log_n_max_q + 4'b0001;
							end
						default:
							begin
								n_max_d = n_max_q;
								log_n_max_d = log_n_max_q;
							end
					endcase
				
					// Considerazione del numero di ripetizioni della gamma dei colori
					case ({sw_col_synch[1], sw_col_synch[0],
							log_n_col_q[3] & ~log_n_col_q[2] & log_n_col_q[1] & log_n_col_q[0],		// 1011, 11
							~(log_n_col_q[3] | log_n_col_q[2] | log_n_col_q[1] | log_n_col_q[0])})
						4'b0100, 4'b0110:		// Dimezzamento del valore
							log_n_col_d = log_n_col_q - 4'b0001;
						4'b1000, 4'b1001:		// Raddoppiamento del valore
							log_n_col_d = log_n_col_q + 4'b0001;
						default:
							log_n_col_d = log_n_col_q;
					endcase
				end
		endcase	
	end
	
	// Registro d'uscita della rete
	always @ (posedge clk, negedge rst) begin
		if (rst == 1'b0)		// Reset asincrono
			begin
				centre_re_q = {36{1'b0}};
				centre_im_q = {36{1'b0}};
				zoom_q = 5'b00000;
				n_max_q = {16{1'b0}};
				log_n_max_q = 4'b0000;
				log_n_col_q = 4'b0000;
				displacement_q = {28{1'b0}};
				offset_q = {28{1'b0}};
			end
		else
			begin
				centre_re_q <= centre_re_d;
				centre_im_q <= centre_im_d;
				zoom_q <= zoom_d;
				n_max_q <= n_max_d;
				log_n_max_q <= log_n_max_d;
				log_n_col_q <= log_n_col_d;
				displacement_q <= displacement_d;
				offset_q <= offset_d;
			end
	end
	
	assign centre_re = centre_re_q;
	assign centre_im = centre_im_q;
	assign zoom = zoom_q;
	assign n_max = n_max_q;
	assign log_n_max = log_n_max_q;
	assign log_n_col = log_n_col_q;

endmodule
