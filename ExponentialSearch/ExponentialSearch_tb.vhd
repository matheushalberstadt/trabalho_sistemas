-------------------------------------------------------------------------
-- Design unit: ExponentialSearch test bench
-- Description: Simula ao mesmo tempo as duas architectures do
--              ExponentialSearch (estrutural e comportamental), cada uma
--              com sua memoria, recebendo os mesmos estimulos.
--              Verifica o resultado (pos) de cada busca e se as duas
--              architectures se comportam igual ciclo a ciclo.
--
-- Memoria (image.txt):
--   end:  0  1  2  3  4  5  6  7  8  9
--   val: 01 03 05 08 0C 10 15 1A 20 2A
-------------------------------------------------------------------------

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

-- Test bench interface is always empty.
entity ExponentialSearch_tb is
end ExponentialSearch_tb;

architecture behavioral of ExponentialSearch_tb is

    constant WIDTH      : integer := 8;
    constant CLK_PERIOD : time    := 20 ns;

    -- Estimulos (iguais para os dois processadores)
    signal clk          : std_logic := '0';
    signal rst          : std_logic;
    signal data         : std_logic_vector(WIDTH - 1 downto 0) := (others => '0');
    signal data_av      : std_logic := '0';

    -- Processador 1: architecture estrutural (ControlPath + DataPath)
    signal pos1, address1               : std_logic_vector(WIDTH - 1 downto 0);
    signal es1_data_in, es1_data_out    : std_logic_vector(WIDTH - 1 downto 0);
    signal done1, sel_mem1, ld_mem1     : std_logic;

    -- Processador 2: architecture comportamental
    signal pos2, address2               : std_logic_vector(WIDTH - 1 downto 0);
    signal es2_data_in, es2_data_out    : std_logic_vector(WIDTH - 1 downto 0);
    signal done2, sel_mem2, ld_mem2     : std_logic;

    -- Ligado pelo process de estimulos quando o reset termina
    signal comparar     : boolean := false;

begin

    ---------------------------------------------------------------------
    -- Processador 1 + memoria 1
    ---------------------------------------------------------------------
    PROCESSOR_STR: entity work.ExponentialSearch(estrutural)
        generic map (
            WIDTH       => WIDTH
        )
        port map (
            clk         => clk,
            rst         => rst,
            data        => data,
            data_av     => data_av,
            pos         => pos1,
            done        => done1,

            -- Interface com a memoria
            address     => address1,
            data_in     => es1_data_in,
            data_out    => es1_data_out,
            sel_mem     => sel_mem1,
            ld_mem      => ld_mem1
        );

    RAM1: entity work.Memory
        generic map (
            DATA_WIDTH    => WIDTH,
            ADDR_WIDTH    => WIDTH,
            imageFileName => "image.txt"
        )
        port map (
            clk         => clk,
            ce          => sel_mem1,
            wr          => ld_mem1,
            address     => address1,
            data_in     => es1_data_out,
            data_out    => es1_data_in
        );

    ---------------------------------------------------------------------
    -- Processador 2 + memoria 2
    ---------------------------------------------------------------------
    PROCESSOR_BEH: entity work.ExponentialSearch(comportamental)
        generic map (
            WIDTH       => WIDTH
        )
        port map (
            clk         => clk,
            rst         => rst,
            data        => data,
            data_av     => data_av,
            pos         => pos2,
            done        => done2,

            -- Interface com a memoria
            address     => address2,
            data_in     => es2_data_in,
            data_out    => es2_data_out,
            sel_mem     => sel_mem2,
            ld_mem      => ld_mem2
        );

    RAM2: entity work.Memory
        generic map (
            DATA_WIDTH    => WIDTH,
            ADDR_WIDTH    => WIDTH,
            imageFileName => "image.txt"
        )
        port map (
            clk         => clk,
            ce          => sel_mem2,
            wr          => ld_mem2,
            address     => address2,
            data_in     => es2_data_out,
            data_out    => es2_data_in
        );

    ---------------------------------------------------------------------
    -- Clock e reset
    ---------------------------------------------------------------------
    clk <= not clk after CLK_PERIOD / 2;
    rst <= '1', '0' after 25 ns;

    ---------------------------------------------------------------------
    -- Comparacao ciclo a ciclo: as duas architectures devem ter
    -- exatamente as mesmas saidas em todos os ciclos.
    ---------------------------------------------------------------------
    process(clk)
    begin
        if falling_edge(clk) and comparar then
            assert done1 = done2 and pos1 = pos2 and
                   address1 = address2 and sel_mem1 = sel_mem2
                report "Architectures diferentes neste ciclo! " &
                       "done1=" & std_logic'image(done1) & " done2=" & std_logic'image(done2) &
                       " pos1=" & to_hstring(pos1) & " pos2=" & to_hstring(pos2) &
                       " address1=" & to_hstring(address1) & " address2=" & to_hstring(address2)
                severity error;
        end if;
    end process;

    ---------------------------------------------------------------------
    -- Estimulos
    ---------------------------------------------------------------------
    process
        variable ciclos : integer;

        -- Envia base, len e key (um por ciclo, com data_av = '1'),
        -- espera o done e confere a posicao encontrada.
        procedure busca(base, len, key, esperado : in integer) is
        begin
            -- Os dados mudam na borda de descida para estarem estaveis
            -- na borda de subida.
            wait until falling_edge(clk);
            data_av <= '1';
            data    <= std_logic_vector(to_unsigned(base, WIDTH));  -- S0
            wait until falling_edge(clk);
            data    <= std_logic_vector(to_unsigned(len, WIDTH));   -- S1
            wait until falling_edge(clk);
            data    <= std_logic_vector(to_unsigned(key, WIDTH));   -- S2
            wait until falling_edge(clk);
            data_av <= '0';
            data    <= (others => '0');

            -- Espera o fim da busca (com limite, para nao travar a simulacao)
            ciclos := 3;
            while done1 /= '1' and done2 /= '1' and ciclos < 100 loop
                wait until falling_edge(clk);
                ciclos := ciclos + 1;
            end loop;

            assert done1 = '1' and done2 = '1'
                report "Timeout: done nao foi ativado nas duas architectures"
                severity error;

            assert pos1 = std_logic_vector(to_unsigned(esperado, WIDTH))
                report "Estrutural: pos = " & to_hstring(pos1) &
                       ", esperado = " & to_hstring(to_unsigned(esperado, WIDTH))
                severity error;

            assert pos2 = std_logic_vector(to_unsigned(esperado, WIDTH))
                report "Comportamental: pos = " & to_hstring(pos2) &
                       ", esperado = " & to_hstring(to_unsigned(esperado, WIDTH))
                severity error;

            report "base=" & integer'image(base) & " len=" & integer'image(len) &
                   " key=" & to_hstring(to_unsigned(key, WIDTH)) &
                   " -> pos1=" & to_hstring(pos1) & " pos2=" & to_hstring(pos2) &
                   " (esperado " & to_hstring(to_unsigned(esperado, WIDTH)) & "), " &
                   integer'image(ciclos) & " ciclos ate o done"
                severity note;

            -- S15 -> S0
            wait until falling_edge(clk);
        end procedure;

    begin
        wait until rst = '0';
        comparar <= true;

        --     base  len   key   esperado
        busca(   0,  10, 16#15#,   6   );   -- encontra no meio
        busca(   0,  10, 16#16#, 16#FF#);   -- nao existe
        busca(   0,   0, 16#05#, 16#FF#);   -- len = 0
        busca(   0,  10, 16#01#,   0   );   -- primeiro elemento
        busca(   0,  10, 16#2A#,   9   );   -- ultimo elemento
        busca(   0,  10, 16#00#, 16#FF#);   -- menor que todos
        busca(   0,  10, 16#30#, 16#FF#);   -- maior que todos
        busca(   2,   5, 16#10#,   3   );   -- base /= 0 (posicao relativa a base)

        report "Fim da simulacao" severity note;
        wait;
    end process;

end behavioral;
