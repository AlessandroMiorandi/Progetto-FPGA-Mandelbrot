// La top level va modificata per sostituire SRAM_writer con lo scheduler che effettivamente calcola il mandelbrot
// Puoi dare un'occhiata alle parti relative a reset (con reset synchronizer), pll (che genera un clock a 100MHz), SRAM e VGAmanager ma potrebbero già andare bene così per quanto mi riguarda


module DE10_LITE_top (CLOCK_50, KEY, VGA_R, VGA_G, VGA_B, VGA_HS, VGA_VS);

	// Clock e reset
	input wire CLOCK_50;
	input wire [1:0] KEY;    // sto utilizzando solo KEY[0] per gestire il reset, KEY[1] verra' utilizzato in seguito

	// Uscite VGA
	output wire [3:0] VGA_R;
	output wire [3:0] VGA_G;
	output wire [3:0] VGA_B;
	output wire VGA_HS;
	output wire VGA_VS;

// =====================================================
// CLOCK E RESET
// =====================================================

	wire clk_100;
	wire pll_locked;
	wire reset;
	wire reset_async;
	wire reset_button; // KEY[0] e' attivo basso

	assign reset_button = ~KEY[0];

	// PLL: 50 MHz -> 100 MHz
	pll100MHz pll_inst (
		.areset (reset_button),
		.inclk0 (CLOCK_50),
		.c0     (clk_100),
		.locked (pll_locked)
	);

	assign reset_async = reset_button | ~pll_locked;

	reset_synchronizer reset_inst (
		.clock       (clk_100),
		.reset_async (reset_async),
		.reset_sync  (reset)
	);


// =====================================================
// SEGNALI SRAM
// =====================================================

	wire [17:0] addr_w;
	wire [4:0] data_w;
	wire req_w;
	wire ack_w;

	wire [14:0] addr_r;
	wire [39:0] q_sram;
	wire req_r;
	wire ack_r;


// =====================================================
// SCRITTORE SRAM
// =====================================================

	SRAM_writer writer_inst (

		.clock  (clk_100),
		.reset  (reset),

		.ack_w  (ack_w),

		.req_w  (req_w),
		.addr_w (addr_w),
		.data   (data_w)

	);


// =====================================================
// CONTROLLER SRAM
// =====================================================

	sram sram_inst (

		.clock  (clk_100),
		.reset  (reset),

		.addr_w (addr_w),
		.data   (data_w),
		.req_w  (req_w),

		.addr_r (addr_r),
		.req_r  (req_r),

		.q      (q_sram),

		.ack_w  (ack_w),
		.ack_r  (ack_r)

	);


// =====================================================
// VGA MANAGER
// =====================================================

	VGAmanager vga_inst (

		.clock     (clk_100),
		.reset     (reset),

		.q_sram    (q_sram),
		.ack_sram  (ack_r),

		.addr_sram (addr_r),
		.req_sram  (req_r),

		.VGA_R     (VGA_R),
		.VGA_G     (VGA_G),
		.VGA_B     (VGA_B),

		.VGA_HS    (VGA_HS),
		.VGA_VS    (VGA_VS)

	);

endmodule
