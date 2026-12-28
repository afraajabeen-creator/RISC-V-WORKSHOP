\m5_TLV_version 1d: tl-x.org
\m5
\SV
   m4_makerchip_module
\TLV
   |arithmetic
      @0
         $reset = *reset;

         // Student ID: 10423
         $a[6:0] = 7'd10;
         $b[3:0] = 4'd4;
         $c[6:0] = 7'd23;

         // Accept input every cycle
         $valid_in = !$reset;

      @1
         // Stage 1: Subtraction
         $diff[6:0] = $a - $b;
         $valid_stage1 = $valid_in;

      @2
         // Stage 2: Multiplication
         $y[15:0] = $diff * $c;
         $valid_out = $valid_stage1;

         // Simulation check
         $cycle_count[7:0] = $reset ? 8'd0 : >>1$cycle_count + 8'd1;
         *failed = $valid_out && ($y != 16'd138);
         *passed = ($cycle_count >= 8'd20) && $valid_out && ($y == 16'd138);
\SV
   endmodule
