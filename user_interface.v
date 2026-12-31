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
* - SW5-SW4 -> ingrandimento o rimpicciolimento, rispettivamente, di un fattore 2
*		della scala usata per la rappresentazione,
* - SW3-SW2 -> aumento o diminuzione, rispettivamente, di un fattore 2 del massimo
*		numero di punti della successione di Mandelbrot calcolabili per ciascun pixel,
* - SW1-SW0 -> duplicazione o dimezzamento del numero di volte per cui la gamma dei
* 		colori usata viene replicata nell'insieme dei possibili indici a cui le succes-
*		sioni dei pixel raggiungono il valore di soglia prefissato, cioè 2;
* 
* per il pulsante, invece, si ha quanto segue:
* - KEY0 -> applicazione delle impostazioni specificate attraverso gli interruttori;
*		il pulsante, quando premuto, dà un valore di 0 logico.
*/

module	user_interface(clk, rst, sw_pos, sw_zoom, sw_n_max, sw_col, key0,
								x_centre, y_centre, zoom, n_max, log_n_max, n_col);
								
input	wire	clk, rst;					// Reset attivo basso e asincrono
input wire [3:0]	sw_pos;				// Traslazione del centro della schermata
input wire [1:0]	sw_zoom;				// Ingrandimento e rimpicciolimento
input wire [1:0]	sw_n_max;			// Raddoppiamento o dimezzamento numero iterazioni
input wire [1:0]	sw_col;				// Raddoppiamento o dimezzamento ripetizioni colori
input	wire	key0;							// Applicazione delle impostazioni
	
output reg signed [35:0]	centre_re;			// Parte reale del centro corrente
output reg signed [35:0]	centre_im;			// Parte immaginaria del centro coorente
output reg [4:0] 	zoom;								// log2 dell'ingrandimento corrente (fino a 2^27)
output reg [15:0] n_max;							// Numero massimo corrente delle iterazioni
output reg [3:0]	log_n_max;						// log2-1 del numero massimo corrente delle iterazioni
output reg [3:0] 	n_col;							// log2 del numero ripetizioni della gamma cromatica (fino a 2^11)

// Segnali dei sincronizzatori dei dati d'ingresso al sistema
// I segnali "int" sono in uscita dal primo registro sincronizzatore, quelli
// "synch" dal secondo, e sono utilizzabili dalla rete.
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
parameter [2:0]	RESET = 2'b000;
parameter [2:0]	WAIT_FOR_PRESS = 2'b011;
parameter [2:0]	WAIT_FOR_RELEASE = 2'b101;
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
reg [3:0]	n_col_d;
reg [3:0]	n_col_q;

// Vettore contentente (11 >> zoom_d) per valutare la fattibilità di uno spostamento
// del centro dell'immagine (le coordinate risultanti non devono uscire da [-2,2]):
// basta sommare/sottrarre displacement_d alle coordinate.
reg signed [29:0]	displacement_d;	// C2, nel formato [3.27]
reg signed [29:0]	displacement_q;
reg signed [28:0]	offset_d;			// C2, [2.27]; entità dello spostamento
reg signed [28:0] offset_q;
// C2, [3.27]; i 29 bit più significativi di centre_re_q con un bit di estensione in testa
reg signed [29:0]	centre_re_cut;
// C2, [3.27]; i 29 bit più significativi di centre_im_q con un bit di estensione in testa
reg signed [29:0]	centre_im_cut;

reg signed [29:0]	sum_displ_im;		// C2, [3.27]; risultato della somma di verifica per la parte immaginaria
reg signed [29:0]	add_displ_im;		// C2, [3.27]; addendo per la somma di verifica per la parte immaginaria
reg signed [35:0]	sum_offs_im;		// C2, [2.34]; risultato per l'aggiornamento della parte immaginaria
reg signed [35:0]	add_offs_im;		// C2, [2.34]; addendo per l'aggiornamento della parte immaginaria

reg signed [29:0] sum_displ_re;		// C2, [3.27]; risultato della somma di verifica per la parte reale
reg signed [29:0]	add_displ_re;		// C2, [3.27]; addendo per la somma di verifica per la parte reale
reg signed [35:0]	sum_offs_re;		// C2, [2.34];	risultato per l'aggiornamento della parte reale
reg signed [35:0]	add_offs_re;		// C2, [2.34]; addendo per l'aggiornamento della parte reale

reg overflow_im;			// Indice dell'essere della somma di verifica dell'ordinata >= 2 o < -2
reg overflow_re;			// Indice dell'essere della somma di verifica dell'ascissa >= 2 o < -2

	// Sincronizzatori dei dati acquisiti attraverso gli interruttori e il pulsante
	always @ (posedge clk, posedge rst)		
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
				key0_int = 1'b0;
				key0_synch = 1'b0;
			end
		else
			begin
				sw_pos_int <= sw_pos;
				sw_pos_synch <= sw_pos_int;
				sw_zoom_int <= sw_zoom;
				sw_zoom_synch <= sw_zoom_int;
				sw_n_max_int <= sw_n_max;
				sw_n_max_synch <= sw_n_max_int;
				sw_col_int <= sw_col;
				sw_col_synch <= sw_col_int;
				key0_int <= key0;
				key0_synch <= key0_int;
			end
	
	// Calcolo dello stato aggiornato della macchina
	always @ (key0_synch) begin		
		case (curr_st)
			RESET:
				next_st = WAIT_FOR_PRESS;
			WAIT_FOR_PRESS:
				next_st = (key0_synch == 1'b0) ? WAIT_FOR_RELEASE : curr_st;
			WAIT_FOR_RELEASE:
				next_st = (key0_synch == 1'b1) ? WAIT_FOR_PRESS : curr_st;
			default:			// Caso di errore nella variabile di stato
				next_st = RESET;
	end
	
	// Aggiornamento dello stato della rete
	always @ (posedge clk, posedge rst)
		if (rst == 1'b0)		// Reset asincrono
			curr_st = RESET;
		else
			curr_st <= next_st;
	
	// Rete combinatoria d'uscita della rete
	// La macchina è definita secondo il modello di Mealy sincrono.
	assign centre_re_cut = {centre_re_q[35], centre_re_q[35:7]};
	assign centre_im_cut = {centre_im_q[35], centre_im_q[35:7]};
	assign sum_displ_im = centre_im_cut + add_displ_im;
	assign sum_offs_im = centre_im_q + add_offs_im;
	assign sum_displ_re = centre_re_cut + add_displ_re;
	assign sum_offs_re = centre_re_q + add_offs_re;
	assign overflow_im = (offset_d[27] == 1'b1) | (sum_displ_im[29] == centre_im_cut[29]);
	assign overflow_re = (offset_d[27] == 1'b1) | (sum_displ_re[29] == centre_re_cut[29]);
	
	always @ (*) begin
		// Pre-assegnamento dei segnali d'uscita
		// centre_re_d = centre_re_q;
		// centre_im_d = centre_im_q;
		zoom_d = zoom_q;
		n_max_d = n_max_q;
		log_n_max_d = log_n_max_q;
		n_col_d = n_col_q;
		displacement_d = displacement_q;
		offset_d = offset_q;
		
		case ({sw_pos_synch[9], sw_pos_synch[8]})
			00, 11:
				begin
					add_displ_im = 30{1'b0};
					add_offs_im = 36{1'b0};
				end
			01:			// Spostamento in basso
				begin
					add_displ_im = -displacement_d;
					add_offs_im = -{offset_d, 7{1'b0}};
				end
			10:			// Spostamento in alto
				begin
					add_displ_im = displacement_d;
					add_offs_im = {offset_d, 7{1'b0}};
				end
		
		case ({sw_pos_synch[7], sw_pos_synch[6]})
			00, 11:
				begin
					add_displ_re = 30{1'b0};
					add_offs_re = 36{1'b0};
				end
			01:			// Spostamento a sinistra
				begin
					add_displ_re = -displacement_d;
					add_offs_re = -{offset_d, 7{1'b0}};
				end
			10:			// Spostamento a destra
				begin
					add_displ_re = displacement_d;
					add_offs_re = {offset_d, 7{1'b0}};
				end
		
		// Calcolo dei segnali d'uscita rispetto allo stato e a quelli d'ingresso
		case (curr_st)
			RESET:
				begin
					centre_re_d = 36{1'b0};
					centre_im_d = 36{1'b0};
					zoom_d = 5'b00000;
					n_max_d = {8{1'b0}, 8{1'b1}};					// 2^8 - 1
					log_n_max_d = 4'b0111;							// log2(n_max_d + 1) - 1
					n_col_d = 4'b0011;								// log2(floor((n_max_d - 1) / 31))
					displacement_d = {3'b011, 27{1'b0}};		// 011 * 2^zoom_d, [3.27]
					offset_d = {2'b01, 27{1'b0}};					// 01 * 2^zoom_d, [2.27]
				end
				
			WAIT_FOR_PRESS:
				begin
					centre_re_d = centre_re_q;
					centre_im_d = centre_im_q;
					zoom_d = zoom_q;
					n_max_d = n_max_q;
					log_n_max_d = log_n_max_q;
					n_col_d = n_col_q;
					displacement_d = displacement_q;
					offset_d = offset_q;
				end
				
			WAIT_FOR_RELEASE:
				begin
					// Considerazione dello zoom
					case ({sw_zoom_synch[5], sw_zoom_synch[4], offset_d[27], offset_d[0]})		// Switch alzati, offset max e offset min
						0100, 0101:				// Rimpicciolimento di un fattore 2 (offset < offset max)
							begin
								zoom_d = zoom_q - 1;
								displacement_d = displacement_q << 1;
								offset_d = offset_q << 1;
							end
						1000, 1010:				// Ingrandimento di un fattore 2 (offset > offset min)
							begin
								zoom_d = zoom_q + 1;
								displacement_d = displacement_q >> 1;
								offset_d = offset_q >> 1;
							end
						default:					// Sia interruttori in uguale stato sia cambio di scala impossibile
							begin
								zoom_d = zoom_q;
								displacement_d = displacement_q;
								offset_d = offset_q;
							end
				
					// Considerazione dell'ordinata del centro
					case ({sw_pos_synch[9], sw_pos_synch[8]})		// Primi due multiplexer
						00, 11:
							begin
								add_displ_im = 30{1'b0};
								add_offs_im = 36{1'b0};
							end
						01:			// Spostamento in basso
							begin
								add_displ_im = -displacement_d;
								add_offs_im = -{offset_d, 7{1'b0}};
							end
						10:			// Spostamento in alto
							begin
								add_displ_im = displacement_d;
								add_offs_im = {offset_d, 7{1'b0}};
							end
					
					case ({overflow_im, sw_pos_synch[9]})			// Terzo multiplexer
						00, 01:		// Assenza di overflow
							centre_im_d = sum_offs_im;
						10:			// Spostamento in basso
							centre_im_d = {1'b1, add_offs_im[35:1]};
						11:			// Spostamento in alto
							centre_im_d = {add_offs_im[34:0], 1'b0};
							
						
					
					// Considerazione dell'ascissa del centro
					case ({sw_pos_synch[7], sw_pos_synch[6]})
						00, 11:
							begin
								add_displ_re = 30{1'b0};
								add_offs_re = 36{1'b0};
							end
						01:			// Spostamento a sinistra
							begin
								add_displ_re = -displacement_d;
								add_offs_re = -{offset_d, 7{1'b0}};
							end
						10:			// Spostamento a destra
							begin
								add_displ_re = displacement_d;
								add_offs_re = {offset_d, 7{1'b0}};
							end
				
					centre_re_d = sum_offs_re;

					// Considerazione del massimo numero di iterazioni
				
					// Considerazione del numero di ripetizioni della gamma dei colori
				end
				
	end
	
	assign centre_re = centre_re_q;
	assign centre_im = centre_im_q;
	assign zoom = zoom_q;
	assign n_max = n_max_q;
	assign log_n_max = log_n_max_q;
	assign n_col = n_col_q;

endmodule
