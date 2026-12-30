// Unsigned saturating event counter. A synchronous clear has priority.
module event_counter (
    input  wire       clk,
    input  wire       clear,
    input  wire       enable,
    output reg  [7:0] count,
    output wire       full
);
    assign full = &count;
    always @(posedge clk) begin
        if (clear)
            count <= 8'd0;
        else if (enable && !full)
            count <= count + 8'd1;
    end
endmodule
