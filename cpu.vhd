--------------------------------------------------------------
-- Project: Simple 8-bit CPU (BrainFuck interpreter)
-- Copyright (C) 2026 2026 Brno University of Technology,
--                    Faculty of Information Technology
-- Author: Jaroslav Mervart <xmervaj00 AT stud.fit.vutbr.cz>
--
-- This file is licensed under the GNU General Public License
-- version 3 or later. See the LICENSE file for details.
--------------------------------------------------------------
-- cpu.vhd: Simple 8-bit CPU (BrainFuck interpreter)

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.std_logic_arith.all;
  use ieee.std_logic_unsigned.all;

  -- ----------------------------------------------------------------------------
  --                        Entity declaration
  -- ----------------------------------------------------------------------------

entity cpu is
  port (
    CLK        : in  std_logic;                     -- hodinovy signal
    RESET      : in  std_logic;                     -- asynchronni reset procesoru
    EN         : in  std_logic;                     -- povoleni cinnosti procesoru

    -- synchronni pamet RAM
    DATA_ADDR  : out std_logic_vector(12 downto 0); -- adresa do pameti
    DATA_WDATA : out std_logic_vector(7 downto 0);  -- mem[DATA_ADDR] <- DATA_WDATA pokud DATA_EN='1'
    DATA_RDATA : in  std_logic_vector(7 downto 0);  -- DATA_RDATA <- ram[DATA_ADDR] pokud DATA_EN='1'
    DATA_RDWR  : out std_logic;                     -- cteni (1) / zapis (0)
    DATA_EN    : out std_logic;                     -- povoleni cinnosti

    -- vstupni port
    IN_DATA    : in  std_logic_vector(7 downto 0);  -- IN_DATA <- stav klavesnice pokud IN_VLD='1' a IN_REQ='1'
    IN_VLD     : in  std_logic;                     -- data platna
    IN_REQ     : out std_logic;                     -- pozadavek na vstup data

    -- vystupni port
    OUT_DATA   : out std_logic_vector(7 downto 0);  -- zapisovana data
    OUT_BUSY   : in  std_logic;                     -- LCD je zaneprazdnen (1), nelze zapisovat
    OUT_INV    : out std_logic;                     -- pozadavek na aktivaci inverzniho zobrazeni (1)
    OUT_WE     : out std_logic;                     -- LCD <- OUT_DATA pokud OUT_WE='1' a OUT_BUSY='0'

    -- stavove signaly
    READY      : out std_logic;                     -- hodnota 1 znamena, ze byl procesor inicializovan
    DONE       : out std_logic                      -- hodnota 1 znamena, ze procesor ukoncil vykonavani programu (narazil na instrukci halt)
  );
end entity;

-- ----------------------------------------------------------------------------
--                      Architecture declaration
-- ----------------------------------------------------------------------------

architecture behavioral of cpu is
  -- PC
  signal pc_inc, pc_dec, pc_ld : std_logic                     := '0';
  signal pc_reg                : std_logic_vector(12 downto 0) := (others => '0');
  -- RAS
  signal ras_top           : std_logic_vector(12 downto 0) := (others => '0');
  signal ras_push, ras_pop : std_logic                     := '0';
  type ras_array_type is array (0 to 15) of std_logic_vector(12 downto 0);
  signal ras_mem : ras_array_type := (others => (others => '0'));
  -- PTR
  signal ptr_reg          : std_logic_vector(12 downto 0) := (others => '0');
  signal ptr_inc, ptr_dec : std_logic                     := '0';
  -- CNT
  signal cnt_reg                    : std_logic_vector(12 downto 0) := (others => '0');
  signal cnt_inc, cnt_dec, cnt_zero : std_logic                     := '0';
  -- MUX1
  signal mux1_sel : std_logic := '0';

  -- MUX2
  signal mux2_sel : std_logic_vector(1 downto 0) := "00";

  -- RAM
  -- FSM
  type fsm_state is (
      F_RESET,
      F_INIT_SEARCH,
      F_INIT_CHECK,
      F_FETCH,
      F_DECODE,
      F_PTR_INC,
      F_PTR_DEC,
      F_VAL_INC_READ,
      F_VAL_INC_WRITE,
      F_VAL_DEC_READ,
      F_VAL_DEC_WRITE,
      F_WRITE,
      F_WRITE_EXEC,
      F_READ,
      F_LOOP_START,      -- [
      F_LOOP_START_EXEC, -- [
      F_LOOP_SKIP_CHECK,
      F_LOOP_SKIP_FETCH,
      F_LOOP_SKIP_DECODE,
      F_LOOP_END,        -- ]
      F_LOOP_END_EXEC,   -- ]
      F_DO_WHILE_START,  -- (
      F_HALT             -- @

    );
  signal current_state, next_state : fsm_state := F_RESET;

begin

  -- pri tvorbe kodu reflektujte rady ze cviceni INP, zejmena mejte na pameti, ze 
  --   - nelze z vice procesu ovladat stejny signal,
  --   - je vhodne mit jeden proces pro popis jedne hardwarove komponenty, protoze pak
  --      - u synchronnich komponent obsahuje sensitivity list pouze CLK a RESET a 
  --      - u kombinacnich komponent obsahuje sensitivity list vsechny ctene signaly. 
  -- FSM
  FSM_state_switch: process (CLK, RESET)
  begin
    if RESET = '1' then
      current_state <= F_RESET;
    elsif rising_edge(CLK) then
      current_state <= next_state;
    end if;
  end process;

  FSM_logic: process (current_state, cnt_zero, DATA_RDATA, EN, IN_VLD, OUT_BUSY)
  begin
    -- pc
    pc_inc <= '0';
    pc_dec <= '0';
    pc_ld <= '0';
    -- ras
    ras_push <= '0';
    ras_pop <= '0';
    -- ptr
    ptr_inc <= '0';
    ptr_dec <= '0';
    -- cnt
    cnt_inc <= '0';
    cnt_dec <= '0';
    -- mx1
    mux1_sel <= '0';
    --mx2
    mux2_sel <= (others => '0');

    DATA_RDWR <= '1'; -- READ
    DATA_EN <= '1';
    IN_REQ <= '0'; -- don't request data
    OUT_DATA <= DATA_RDATA;
    OUT_WE <= '0';
    READY <= '1';
    DONE <= '0';

    next_state <= current_state;

    case current_state is
      when F_RESET =>
        READY <= '0';
        if EN = '1' then
          next_state <= F_INIT_SEARCH;
        end if;

      when F_INIT_SEARCH =>
        READY <= '0';
        mux1_sel <= '1'; -- PTR --> ptr should be 0
        DATA_EN <= '1';
        DATA_RDWR <= '1'; -- READ
        next_state <= F_INIT_CHECK;

      when F_INIT_CHECK =>
        READY <= '0';
        ptr_inc <= '1';

        if DATA_RDATA = x"40" then -- if "@", ptr_reg already incremented
          next_state <= F_FETCH;
        else
          next_state <= F_INIT_SEARCH;
        end if;

      when F_FETCH =>
        READY <= '1';
        mux1_sel <= '0'; -- read from pc addr
        DATA_EN <= '1'; -- enable memory
        DATA_RDWR <= '1'; -- READ
        next_state <= F_DECODE;

      when F_DECODE =>
        READY <= '1';
        case DATA_RDATA is
          when x"2B" => next_state <= F_VAL_INC_READ; -- "+"
          when x"2C" => next_state <= F_READ; -- ","
          when x"2D" => next_state <= F_VAL_DEC_READ; -- "-"
          when x"2E" => next_state <= F_WRITE; -- "."
          when x"3C" => next_state <= F_PTR_DEC; -- "<" 
          when x"3E" => next_state <= F_PTR_INC; -- ">"
          when x"40" => next_state <= F_HALT; -- "@"
          when x"5B" => next_state <= F_LOOP_START; -- "["
          when x"5D" => next_state <= F_LOOP_END; -- "]"
          when x"28" => next_state <= F_DO_WHILE_START; -- "("
          when x"29" => next_state <= F_LOOP_END; -- ")"
          when others =>
            pc_inc <= '1';
            next_state <= F_FETCH;
        end case;

      when F_PTR_INC =>
        ptr_inc <= '1';
        pc_inc <= '1';
        next_state <= F_FETCH;

      when F_PTR_DEC =>
        ptr_dec <= '1';
        pc_inc <= '1';
        next_state <= F_FETCH;

      when F_VAL_INC_READ =>
        mux1_sel <= '1';
        DATA_EN <= '1';
        DATA_RDWR <= '1';
        next_state <= F_VAL_INC_WRITE;

      when F_VAL_DEC_READ =>
        mux1_sel <= '1';
        DATA_EN <= '1';
        DATA_RDWR <= '1';
        next_state <= F_VAL_DEC_WRITE;

      when F_VAL_INC_WRITE =>
        mux1_sel <= '1';
        mux2_sel <= "01"; -- DATA_RDATA + 1
        DATA_EN <= '1';
        DATA_RDWR <= '0';
        pc_inc <= '1';
        next_state <= F_FETCH;

      when F_VAL_DEC_WRITE =>
        mux1_sel <= '1';
        mux2_sel <= "10"; -- DATA_RDATA + 1
        DATA_EN <= '1';
        DATA_RDWR <= '0';
        pc_inc <= '1';
        next_state <= F_FETCH;

      when F_WRITE =>
        mux1_sel <= '1';
        DATA_EN <= '1';
        DATA_RDWR <= '1';
        next_state <= F_WRITE_EXEC;

      when F_WRITE_EXEC =>
        mux1_sel <= '1';
        DATA_EN <= '1';
        DATA_RDWR <= '1';

        if OUT_BUSY = '0' then -- wait until resource isn't busy
          OUT_WE <= '1';
          pc_inc <= '1';
          next_state <= F_FETCH;
        end if;

      when F_READ =>
        IN_REQ <= '1'; -- set request for data
        if IN_VLD = '1' then -- if data is valid
          mux1_sel <= '1';
          mux2_sel <= "00";
          DATA_EN <= '1';
          DATA_RDWR <= '0';
          pc_inc <= '1';
          next_state <= F_FETCH;
        end if;

      when F_DO_WHILE_START =>
        ras_push <= '1';
        pc_inc <= '1';
        next_state <= F_FETCH;

      when F_LOOP_START =>
        mux1_sel <= '1';
        DATA_EN <= '1';
        DATA_RDWR <= '1';
        next_state <= F_LOOP_START_EXEC;

      when F_LOOP_START_EXEC =>
        pc_inc <= '1';

        if DATA_RDATA = "00000000" then
          cnt_inc <= '1'; -- begin search
          next_state <= F_LOOP_SKIP_FETCH;
        else
          ras_push <= '1';
          next_state <= F_FETCH;
        end if;

      when F_LOOP_SKIP_FETCH =>
        mux1_sel <= '0'; -- PC
        DATA_EN <= '1';
        DATA_RDWR <= '1';
        next_state <= F_LOOP_SKIP_DECODE;

      when F_LOOP_SKIP_DECODE =>
        pc_inc <= '1';
        if DATA_RDATA = x"5B" then -- found another "["
          cnt_inc <= '1';
          next_state <= F_LOOP_SKIP_FETCH;
        elsif DATA_RDATA = x"5D" then -- found "]"
          cnt_dec <= '1';
          next_state <= F_LOOP_SKIP_CHECK;
        else
          next_state <= F_LOOP_SKIP_FETCH; -- ignore other characters
        end if;

      when F_LOOP_SKIP_CHECK =>
        if cnt_zero = '1' then
          next_state <= F_FETCH;
        else
          next_state <= F_LOOP_SKIP_FETCH;
        end if;

      when F_LOOP_END =>
        mux1_sel <= '1';
        DATA_EN <= '1';
        DATA_RDWR <= '1';
        next_state <= F_LOOP_END_EXEC;

      when F_LOOP_END_EXEC =>
        mux1_sel <= '1';
        DATA_EN <= '1';
        DATA_RDWR <= '1';

        if DATA_RDATA /= "00000000" then
          pc_ld <= '1';
          next_state <= F_FETCH;
        else
          ras_pop <= '1';
          pc_inc <= '1';
          next_state <= F_FETCH;
        end if;

      when F_HALT =>
        DONE <= '1';

      when others =>
        next_state <= F_RESET;
    end case;
  end process;

  -- cnt
  CNT: process (CLK, RESET)
  begin
    if RESET = '1' then
      cnt_reg <= (others => '0');
    elsif rising_edge(CLK) then
      if cnt_inc = '1' then
        cnt_reg <= cnt_reg + 1; -- "["
      elsif cnt_dec = '1' then
        cnt_reg <= cnt_reg - 1; -- "]"
      end if;
    end if;
  end process;
  -- compare component
  cnt_zero <= '1' when cnt_reg = "0000000000000" else '0';

  PTR: process (CLK, RESET)
  begin
    if RESET = '1' then
      ptr_reg <= (others => '0');
    elsif rising_edge(CLK) then
      if ptr_inc = '1' then
        ptr_reg <= ptr_reg + 1;
      elsif ptr_dec = '1' then
        ptr_reg <= ptr_reg - 1;
      end if;
    end if;
  end process;

  -- RAS
  RAS: process (CLK, RESET)
  begin
    if RESET = '1' then
      ras_mem <= (others => (others => '0'));
    elsif rising_edge(CLK) then
      if ras_push = '1' then
        ras_mem(1 to 15) <= ras_mem(0 to 14);
        --        ras_mem(0) <= pc_reg;
        ras_mem(0) <= pc_reg + 1;
      elsif ras_pop = '1' then
        ras_mem(0 to 14) <= ras_mem(1 to 15);
        ras_mem(15) <= (others => '0');
      end if; -- if ras actions
    end if; -- if reset...
  end process;

  ras_top <= ras_mem(0);

  PC: process (CLK, RESET)
  begin
    if RESET = '1' then
      pc_reg <= (others => '0');
    elsif rising_edge(CLK) then
      if pc_ld = '1' then -- RAS takes priority, should by some weird reason pc_inc/dec be set
        pc_reg <= ras_top;
      elsif pc_inc = '1' then
        pc_reg <= pc_reg + 1;
      elsif pc_dec = '1' then
        pc_reg <= pc_reg - 1;
      end if; -- if pc actions
    end if; -- if reset...
  end process;

  -- mux1 is a combinational component. 
  DATA_ADDR <= pc_reg when mux1_sel = '0' else ptr_reg;

  -- mux2 is a combinational component.
  DATA_WDATA <= IN_DATA        when mux2_sel = "00" else
                DATA_RDATA + 1 when mux2_sel = "01" else
                DATA_RDATA - 1 when mux2_sel = "10" else
                (others => '0');

  OUT_INV <= '0'; -- optional part
end architecture;

