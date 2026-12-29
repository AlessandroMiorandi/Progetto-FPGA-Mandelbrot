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
								
input	wire	clk, rst;					// Reset attivo alto e asincrono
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
reg signed [30:0]	displacement_d;								// C2, nel formato [4.27]
reg signed [30:0]	displacement_q;
reg signed [30:0]	offset_d;										// C2, [4.27]; entità dello spostamento
reg signed [30:0] offset_q;
// C2, [4.27]; i 29 bit più significativi di centre_re_q con due bit di estensione in testa
reg signed [30:0]	centre_re_cut;
// C2, [4.27]; i 29 bit più significativi di centre_im_q con due bit di estensione in testa
reg signed [30:0]	centre_im_cut;
reg signed [30:0]	sum_up, sum_down, sum_left, sum_right;	// C2, [4.27]; risultati delle somme per la verifica

	// Sincronizzatori dei dati acquisiti dagli interruttori e dal pulsante
	always @ (posedge clk, posedge rst)		
		if (rst == 1'b1)			// Reset asincrono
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
		if (rst == 1'b1)		// Reset asincrono
			curr_st = RESET;
		else
			curr_st <= next_st;
	
	// Calcolo dei segnali in uscita dalla rete
	// La macchina è definita secondo il modello di Mealy sincrono.
	assign sum_up = centre_im_cut + displacement_d;
	assign sum_down = centre_im_cut - displacement_d;
	assign sum_left = centre_re_cut - displacement_d;
	assign sum_right = centre_re_cut + displacement_d;
	always @ (*) begin
		centre_re_d = centre_re_q;
		centre_re_cut = {2{centre_re_q[35]}, centre_re_q[35:7]};
		centre_im_d = centre_im_q;
		centre_im_cut = {2{centre_im_q[35]}, centre_im_q[35:7]};
		zoom_d = zoom_q;
		n_max_d = n_max_q;
		log_n_max_d = log_n_max_q;
		n_col_d = n_col_q;
		displacement_d = displacement_q;
		offset_d = offset_q;
		
		case (curr_st)
		
			RESET:
				begin
					centre_re_d = 36{1'b0};
					centre_im_d = 36{1'b0};
					zoom_d = 5'b00000;
					n_max_d = {8{1'b0}, 8{1'b1}};					// 2^8 - 1
					log_n_max_d = 4'b0111;							// log2(n_max + 1) - 1
					n_col_d = 4'b0011;								// floor((n_max - 1) / 31)
					displcaement_d = {4'b0011, 27{1'b0}};		// 011 * 2^zoom_q
					offset_d = {4'b0001, 27{1'b0}};				// 001 * 2^zoom_q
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
					if (sw_zoom_synch[1] != sw_zoom_synch[0])
						begin
							if (sw_zoom_synch[1])	// SW5, ingrandimento
								begin
									if (zoom_q < 27)	// 27 è il massimo numero di x2 dello zoom
										zoom_d = zoom_q + 1;
										displacement_d = displacement_q << 1;
										offset_d = offset_q << 1;
								end
							else							// SW4, rimpicciolimento
								begin
									if (zoom_q > 0)
										zoom_d = zoom_q - 1;
										displacement_d = displacement_q >> 1;
										offset_d = offset_q >> 1;
								end
						end
				
					// Considerazione dell'ordinata del centro
					if (sw_zoom_synch[3] != sw_zoom_synch[2])
						case (1)
							sw_zoom_synch[3] & 
							
				
				
					// Considerazione dell'ascissa del centro
				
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











































