// Genera a partire da un segnale di reset completamente asincrono un reset asincrono sul fronte in salita e sincrono
// sul fronte in discesa per evitare problemi legati alla metastabilità del flip flop durante la salita del reset 


module reset_synchronizer (clock, reset_async, reset_sync);
    input wire clock;
    input wire reset_async;
    output wire reset_sync;


    reg [1:0] sync_ff;

    always @(posedge clock or posedge reset_async) begin

        if (reset_async)
            sync_ff <= 2'b11;

        else
            sync_ff <= {sync_ff[0], 1'b0};

    end

    assign reset_sync = sync_ff[1];

endmodule
