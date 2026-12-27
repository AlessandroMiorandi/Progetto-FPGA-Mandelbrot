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
* per i pulsanti, invece, si ha quanto segue:
* - KEY0 -> applicazione delle impostazioni specificate attraverso gli interruttori.
*/

module	user_interface(clk, rst, sw_pos, sw_zoom, sw_n_max, sw_col, key0,
								x_centre, y_centre, zoom, n_max, n_col);
								
input	wire	clk, rst;
input wire [3:0]	sw_pos;
input wire [1:0]	sw_zoom;
input wire [1:0]	sw_n_max;
input wire [1:0]	sw_col;
input	wire	key0;
	
output reg [35:0]	x_centre;
output reg [35:0]	y_centre;
output reg [26:0] zoom;
output reg [15:0] n_max;
output reg [10:0] n_col;

	
	
endmodule


























