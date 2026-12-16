transcript on
if {[file exists rtl_work]} {
	vdel -lib rtl_work -all
}
vlib rtl_work
vmap work rtl_work

vlog  -work work +incdir+C:/Users/Alessandro/Documents/Verilog\ progetto\ Saletti/Progetto-FPGA-Mandelbrot {C:/Users/Alessandro/Documents/Verilog progetto Saletti/Progetto-FPGA-Mandelbrot/sram.v}
vlog  -work work +incdir+C:/Users/Alessandro/Documents/Verilog\ progetto\ Saletti/Progetto-FPGA-Mandelbrot {C:/Users/Alessandro/Documents/Verilog progetto Saletti/Progetto-FPGA-Mandelbrot/ram32k.v}

