module parity_checker_structural (
    input  logic [3:0] data,
    input  logic       p_even,
    input  logic       p_odd,
    output logic       error_even,
    output logic       error_odd,
    output logic       valid
);

    // -------------------------------------------------------------------------
    // Grupo Par: data[2], data[0], p_even
    // Paridad Par estricta: XOR(data[2], data[0], p_even) = 0
    // Si el resultado es 1 hay error -> error_even = XOR de los tres
    // -------------------------------------------------------------------------
    logic xor_even_step;

    xor u_xor_even_0 (xor_even_step, data[2], data[0]);
    xor u_xor_even_1 (error_even, xor_even_step, p_even);

    // -------------------------------------------------------------------------
    // Grupo Impar: data[3], data[1], p_odd
    // Paridad Impar estricta: XOR(data[3], data[1], p_odd) = 1
    // Si el resultado es 0 hay error -> error_odd = NOT(XOR de los tres)
    // -------------------------------------------------------------------------
    logic xor_odd_step;
    logic xor_odd_full;

    xor u_xor_odd_0 (xor_odd_step, data[3], data[1]);
    xor u_xor_odd_1 (xor_odd_full, xor_odd_step, p_odd);
    not u_not_odd   (error_odd, xor_odd_full);

    // -------------------------------------------------------------------------
    // valid: se activa solo si ambos grupos cumplen su regla de paridad
    // valid = NOT(error_even) AND NOT(error_odd)
    // -------------------------------------------------------------------------
    logic not_error_even;
    logic not_error_odd;

    not u_not_error_even (not_error_even, error_even);
    not u_not_error_odd  (not_error_odd, error_odd);
    and u_and_valid      (valid, not_error_even, not_error_odd);

endmodule