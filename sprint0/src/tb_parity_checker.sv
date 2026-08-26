// CE3201 | Taller de Diseño Digital
// Sprint 0 - User Story 2.3: Testbench Questa y Ejecucion Local
// Modulo: tb_parity_checker
// Descripcion: Valida parity_checker_top contra condiciones de 2 estados,
//              alta impedancia ('Z') y valores indeterminados ('X').
//              El modelo bajo prueba se selecciona en tiempo de compilacion:
//                 vlog +define+STRUCTURAL -> parity_checker_structural
//                 vlog (sin define)       -> parity_checker_behavioral
//
// Formato de salida compatible con parse_logs.py:
//   [PASS] / [FAIL] / [INFO] / [WARN]

`timescale 1ns/1ps

module tb_parity_checker;

    // -------------------------------------------------------------------------
    // DUT signals
    // -------------------------------------------------------------------------
    logic [3:0] data;
    logic       p_even;
    logic       p_odd;
    logic       error_even;
    logic       error_odd;
    logic       valid;

    // -------------------------------------------------------------------------
    // DUT instantiation
    // -------------------------------------------------------------------------
    parity_checker_top dut (
        .data       (data),
        .p_even     (p_even),
        .p_odd      (p_odd),
        .error_even (error_even),
        .error_odd  (error_odd),
        .valid      (valid)
    );

    // -------------------------------------------------------------------------
    // Test counters
    // -------------------------------------------------------------------------
    int total_tests;
    int passed_tests;
    int failed_tests;

    // -------------------------------------------------------------------------
    // Task: apply_and_check
    // -------------------------------------------------------------------------
    task automatic apply_and_check(
        input logic [3:0] t_data,
        input logic       t_p_even,
        input logic       t_p_odd,
        input logic       exp_error_even,
        input logic       exp_error_odd,
        input logic       exp_valid,
        input string      test_name
    );
        logic ee, eo, v;
        logic has_nondet;

        data   = t_data;
        p_even = t_p_even;
        p_odd  = t_p_odd;
        #10;

        ee = error_even;
        eo = error_odd;
        v  = valid;

        total_tests++;

        // Entradas no deterministas: solo verificamos que la salida sea X
        has_nondet = (^t_data === 1'bx) || (t_p_even === 1'bx) || (t_p_odd === 1'bx)
                   || (^t_data === 1'bz) || (t_p_even === 1'bz) || (t_p_odd === 1'bz);

        if (has_nondet) begin
            if ((ee === 1'bx || ee === 1'bz) ||
                (eo === 1'bx || eo === 1'bz) ||
                (v  === 1'bx || v  === 1'bz)) begin
                $display("[PASS] %s | entrada no-determinista propaga X/Z correctamente | data=%b p_even=%b p_odd=%b | ee=%b eo=%b v=%b",
                    test_name, t_data, t_p_even, t_p_odd, ee, eo, v);
                passed_tests++;
            end else begin
                $display("[FAIL] %s | entrada no-determinista deberia propagar X/Z | data=%b p_even=%b p_odd=%b | ee=%b eo=%b v=%b",
                    test_name, t_data, t_p_even, t_p_odd, ee, eo, v);
                failed_tests++;
            end
        end else begin
            if ((ee === exp_error_even) && (eo === exp_error_odd) && (v === exp_valid)) begin
                $display("[PASS] %s | data=%b p_even=%b p_odd=%b | ee=%b eo=%b v=%b",
                    test_name, t_data, t_p_even, t_p_odd, ee, eo, v);
                passed_tests++;
            end else begin
                $display("[FAIL] %s | data=%b p_even=%b p_odd=%b",
                    test_name, t_data, t_p_even, t_p_odd);
                $display("[FAIL]   obtenido : ee=%b eo=%b v=%b", ee, eo, v);
                $display("[FAIL]   esperado : ee=%b eo=%b v=%b", exp_error_even, exp_error_odd, exp_valid);
                failed_tests++;
            end
        end
    endtask

    // -------------------------------------------------------------------------
    // Main test sequence
    // -------------------------------------------------------------------------
    initial begin
        total_tests  = 0;
        passed_tests = 0;
        failed_tests = 0;

        `ifdef STRUCTURAL
            $display("[INFO] Modelo bajo prueba: parity_checker_structural");
        `else
            $display("[INFO] Modelo bajo prueba: parity_checker_behavioral");
        `endif

        $display("[INFO] ============================================================");
        $display("[INFO] TB parity_checker - CE3201 Sprint 0");
        $display("[INFO] ============================================================");

        // =====================================================================
        // SECCION 1: Condiciones de 2 estados
        // Grupo Par   {data[2], data[0], p_even}: error_even = XOR(3) debe ser 0
        // Grupo Impar {data[3], data[1], p_odd }: error_odd  = ~XOR(3) debe ser 0
        // =====================================================================
        $display("[INFO] --- Seccion 1: Casos 2-estado ---");

        // Ambos grupos validos
        apply_and_check(4'b0010, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, "TC01_ambos_ok");
        apply_and_check(4'b1100, 1'b1, 1'b0, 1'b0, 1'b0, 1'b1, "TC02_ambos_ok");
        apply_and_check(4'b1111, 1'b0, 1'b1, 1'b0, 1'b0, 1'b1, "TC03_ambos_ok");
        apply_and_check(4'b0100, 1'b1, 1'b1, 1'b0, 1'b0, 1'b1, "TC04_ambos_ok");
        apply_and_check(4'b1000, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, "TC05_ambos_ok");
        apply_and_check(4'b0000, 1'b0, 1'b1, 1'b0, 1'b0, 1'b1, "TC06_ambos_ok");
        apply_and_check(4'b1010, 1'b0, 1'b1, 1'b0, 1'b0, 1'b1, "TC07_ambos_ok");

        // Solo error_even
        apply_and_check(4'b0010, 1'b1, 1'b0, 1'b1, 1'b0, 1'b0, "TC08_error_even");
        apply_and_check(4'b0110, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, "TC09_error_even");

        // Solo error_odd
        apply_and_check(4'b0000, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, "TC10_error_odd");
        apply_and_check(4'b0010, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, "TC11_error_odd");
        apply_and_check(4'b1111, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, "TC12_error_odd");

        // Ambos grupos con error
        apply_and_check(4'b0001, 1'b0, 1'b0, 1'b1, 1'b1, 1'b0, "TC13_ambos_error");
        apply_and_check(4'b1100, 1'b0, 1'b1, 1'b1, 1'b1, 1'b0, "TC14_ambos_error");
        apply_and_check(4'b0101, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, "TC15_error_odd_only");

        // =====================================================================
        // SECCION 2: Alta impedancia ('Z')
        // =====================================================================
        $display("[INFO] --- Seccion 2: Alta impedancia (Z) ---");

        apply_and_check(4'bzzzz, 1'b0, 1'b0, 1'bx, 1'bx, 1'bx, "TC16_data_Z");
        apply_and_check(4'b0000, 1'bz, 1'b1, 1'bx, 1'bx, 1'bx, "TC17_p_even_Z");
        apply_and_check(4'b1010, 1'b0, 1'bz, 1'bx, 1'bx, 1'bx, "TC18_p_odd_Z");
        apply_and_check(4'b0z10, 1'b0, 1'b1, 1'bx, 1'bx, 1'bx, "TC19_data_parcial_Z");

        // =====================================================================
        // SECCION 3: Valores indeterminados ('X')
        // =====================================================================
        $display("[INFO] --- Seccion 3: Valores indeterminados (X) ---");

        apply_and_check(4'bxxxx, 1'b0, 1'b0, 1'bx, 1'bx, 1'bx, "TC20_data_X");
        apply_and_check(4'b0000, 1'bx, 1'b1, 1'bx, 1'bx, 1'bx, "TC21_p_even_X");
        apply_and_check(4'b1010, 1'b0, 1'bx, 1'bx, 1'bx, 1'bx, "TC22_p_odd_X");
        apply_and_check(4'b0x10, 1'bx, 1'b1, 1'bx, 1'bx, 1'bx, "TC23_mixed_X");

        // =====================================================================
        // RESUMEN
        // =====================================================================
        $display("[INFO] ============================================================");
        $display("[INFO] RESUMEN: %0d/%0d pruebas pasaron, %0d fallaron",
            passed_tests, total_tests, failed_tests);
        if (failed_tests == 0)
            $display("[INFO] RESULTADO FINAL: TODOS LOS TESTS PASARON");
        else
            $display("[INFO] RESULTADO FINAL: HAY FALLOS - REVISAR");
        $display("[INFO] ============================================================");

        $finish;
    end

endmodule