-- cpu.vhd: Simple 8-bit CPU (BrainFuck interpreter)
-- Copyright (C) 2026 Brno University of Technology,
--                    Faculty of Information Technology
-- Author(s): Jaroslav Mervart <xmervaj00 AT stud.fit.vutbr.cz>
--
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
  -- Program counter
  signal pc_inc, pc_dec, pc_ld : std_logic                     := '0';
  signal pc_val                : std_logic_vector(12 downto 0) := (others => '0');
  -- RAS
  signal ras_top           : std_logic_vector(12 downto 0) := (others => '0');
  signal ras_push, ras_pop : std_logic                     := '0';

  -- PTR
  signal ptr_val : std_logic_vector(12 downto 0) := (others => '0');
  -- CNT
  -- MUX1
  signal mux1_sel : std_logic := '0';

  -- MUX2
  signal mux2_sel : std_logic(2 downto 0) := "00";

  -- RAM
  -- FSM
begin

  -- pri tvorbe kodu reflektujte rady ze cviceni INP, zejmena mejte na pameti, ze
  --   - nelze z vice procesu ovladat stejny signal,
  --   - je vhodne mit jeden proces pro popis jedne hardwarove komponenty, protoze pak
  --      - u synchronnich komponent obsahuje sensitivity list pouze CLK a RESET a
  --      - u kombinacnich komponent obsahuje sensitivity list vsechny ctene signaly.
  PC: process (CLK, RESET)
  begin
    if RESET = '1' then
      pc_val <= (others => '0');
    elsif rising_edge(CLK) then
      if pc_ld = '1' then -- RAS takes priority, should by some weird reason pc_inc/dec be set
        pc_val <= ras_top;
      elsif pc_inc = '1' then
        pc_val <= pc_val + '1';
      elsif pc_dec = '1' then
        pc_val <= pc_val - '1';
      end if; -- if pc actions
    end if; -- if reset...
  end process;

  -- mux1 je kombinacna komponenta, pre fajnsmekrov DATA_ADDR <= pc_val when sel = '0' else ptr_val;
  MUX1: process (pc_val, mux1_sel, ptr_val)
  begin
    if mux1_sel = '0' then
      DATA_ADDR <= pc_val;
    elsif mux1_sel = '1' then
      DATA_ADDR <= ptr_val;
    end if;
  end process;

  -- DATA_WDATA -- SKONCIL SI TU!!!
  MUX2: process (ptr_val)
  end architecture;

