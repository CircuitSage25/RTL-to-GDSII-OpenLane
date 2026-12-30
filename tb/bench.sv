`timescale 1ns/1ps
module tb;
    reg clk=0, clear=1, enable=0;
    wire [7:0] count;
    wire full;
    event_counter dut (clk, clear, enable, count, full);
    integer i, expected, holds, saturated;
    always #5 clk = ~clk;
    initial begin
        $dumpfile("build/trace.vcd");
        $dumpvars(0, tb);
        expected = 0;
        holds = 0;
        saturated = 0;
        for (i=0; i<540; i=i+1) begin
            clear = (i==0 || i==263);
            enable = (i<260 || i==263 || i%7!=0);
            @(posedge clk);
            if (clear) expected = 0;
            else if (!enable) holds = holds+1;
            else if (expected==255) saturated = saturated+1;
            else expected = expected+1;
            #1;
            if (count !== expected[7:0] || full !== (expected==255))
                $fatal(1,"cycle %d expected %d got %d full=%b",i,expected,count,full);
            @(negedge clk);
        end
        if (saturated==0 || holds==0) $fatal(1,"Uncovered counter behavior");
        $display("PASS 540 cycles, %0d disabled, %0d increments blocked at full",holds,saturated);
        $finish;
    end
endmodule
