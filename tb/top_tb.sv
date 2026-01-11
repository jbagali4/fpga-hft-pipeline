`timescale 1ns/1ps
module top_tb;

  localparam int W = 128;

  logic clk;
  logic rst_n;

  // Simple clock: 100MHz (10ns period)
  initial clk = 0;
  always #5 clk = ~clk;

  // Instantiate interfaces
  stream_if #(W) in_if  (.clk(clk));
  stream_if #(W) out_if (.clk(clk));

  // DUT
  reg_stage #(.W(W)) dut (
    .clk  (clk),
    .rst_n(rst_n),
    .in   (in_if),
    .out  (out_if)
  );

  // Scoreboarding
  int unsigned sent, recv;
  logic [W-1:0] exp;
  logic [W-1:0] expected_q[$];  // simple queue

  // Drive defaults
  initial begin
    in_if.valid = 0;
    in_if.data  = '0;
    out_if.ready = 0;
  end

  // Reset
  initial begin
    rst_n = 0;
    repeat (5) @(posedge clk);
    rst_n = 1;
  end

  // Random backpressure downstream
  always_ff @(posedge clk) begin
    if (!rst_n) out_if.ready <= 1'b0;
    else        out_if.ready <= $urandom_range(0, 1); // 0/1 randomly
  end

  // Upstream driver: send incrementing packets with random gaps
  always_ff @(posedge clk) begin
    if (!rst_n) begin
      in_if.valid <= 1'b0;
      sent <= 0;
    end else begin
      // By default, keep valid until handshake occurs
      if (in_if.valid && in_if.ready) begin
        in_if.valid <= 1'b0; // drop after successful send
      end

      // If idle, randomly start a new packet
      if (!in_if.valid && ($urandom_range(0, 3) == 0)) begin
        in_if.valid <= 1'b1;
        in_if.data  <= sent;               // payload = packet id
        expected_q.push_back(sent);
        sent <= sent + 1;
      end
    end
  end

  // Monitor / checker
  always_ff @(posedge clk) begin
    if (!rst_n) begin
      recv <= 0;
    end else begin
      if (out_if.valid && out_if.ready) begin
        if (expected_q.size() == 0) begin
          $fatal(1, "Got output but expected queue is empty!");
        end
        exp = expected_q.pop_front();
        if (out_if.data !== exp) begin
          $fatal(1, "Mismatch! got=%0d exp=%0d", out_if.data, exp);
        end
        recv <= recv + 1;
      end
    end
  end

  // Finish after some time
  int timeout;
  initial begin
    // Run for a while generating traffic
    repeat (2000) @(posedge clk);

    // Stop sending new packets
    in_if.valid = 1'b0;

    // Wait for the pipeline + queue to drain (with a timeout)
    timeout = 5000;
    while (expected_q.size() != 0 && timeout > 0) begin
      @(posedge clk);
      timeout--;
    end

    $display("DONE. sent=%0d recv=%0d in_flight=%0d timeout_left=%0d",
             sent, recv, expected_q.size(), timeout);

    if (expected_q.size() != 0) begin
      $fatal(1, "Not all packets drained!");
    end

    $finish;
  end

endmodule


