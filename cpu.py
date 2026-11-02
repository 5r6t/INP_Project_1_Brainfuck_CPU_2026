#------------------------------------------------------------------------------------------------------------
# V teto casti jsou zakladni testy, ktere jsou soucasti zadani
# ===========================================================================================================
# Zasah do teto casti neni dovolen. V pripade, ze potrebujete otestovat funkcnost lepe, zduplikujte si kod
# testu do uzivatelske casti tohoto skriptu a dopiste pozadovanou funkcionalitu
#------------------------------------------------------------------------------------------------------------
# FIX 17/10/2025 test_fastinit

from scripts.cpu_lib import *

@tb_test()
async def test_reset(dut):
    clk_gen = await cpu_dut_init(dut)
    #aktivovat reset, pockat 50ns, deaktivovat reset
    dut.reset.value = 1
    await Timer(50, units='ns')
    dut.reset.value = 0

    #vyhodnotit stav signalu
    assert (dut.data_en.value.binstr in ['0', '1']), "Invalid enable value"
    assert (dut.done.value.binstr == '0'), "Invalid done value"
    assert (dut.ready.value.binstr == '0'), "Invalid ready value"
    assert ((dut.data_en.value.binstr == '0') or ((dut.data_en.value.binstr == '1') and (dut.data_rdwr.value.binstr == '1'))), "Processor should read from the memory"
    assert (dut.in_req.value.binstr == '0'), "Can't request for input data"
    assert (dut.out_we.value.binstr == '0'), "Can't write to the output"

@tb_test()
async def test_init(dut):
    """Procesor initialization test"""
    instcnt, mem, _ = await run_program(dut, '@')
    assert (dut.ready.value.binstr == '1'), "Invalid ready value, should be active"


@tb_test()
async def test_increment(dut):
    """Increment value of the first memory cell, i.e. *ptr++"""
    instcnt, mem, _ = await run_program(dut, '+++@')
    assert (dut.done.value.binstr == '1'), "Invalid done value, should be active"
    assert instcnt == 4
    assert mem[4] == 3


@tb_test()
async def test_decrement(dut):
    """Decrement value of the first memory cell, i.e. *ptr--"""
    instcnt, mem, _ = await run_program(dut, '---@\3')
    assert instcnt == 4
    assert mem[4] == 0


@tb_test()
async def test_move(dut):
    """Move the pointer to the next cell and increment its value"""
    instcnt, mem, _ = await run_program(dut, '>+@')
    assert instcnt == 3
    assert mem[3] == 0
    assert mem[4] == 1

@tb_test()
async def test_print(dut):
    """Print data to the output, i.e. putchar(*ptr)"""
    instcnt, mem, lcd = await run_program(dut, '...@012', timeout_ns=LCD_WAIT_TIME*5 + 1000)
    assert lcd == "000"

@tb_test()
async def test_input(dut):
    """Load data from the input, i.e. *ptr=getchar()"""
    instcnt, mem, lcd = await run_program(dut, ',,,@', kb_data='312', timeout_ns=(KB_WAIT_TIME+LCD_WAIT_TIME)*5 + 100)
    assert mem[4] == ord('2')

    instcnt, mem, lcd = await run_program(dut, ',,,@', kb_data='123', timeout_ns=(KB_WAIT_TIME+LCD_WAIT_TIME)*5 + 100)
    assert mem[4] == ord('3')


@tb_test()
async def test_while_loop(dut):
    """Simple while loop test"""
    instcnt, mem, lcd = await run_program(dut, '[.-]@\3', timeout_ns = LCD_WAIT_TIME*10)
    assert mem[5] == 0
    assert lcd == "\3\2\1"

@tb_test()
async def test_do_loop(dut):
    """Simple do until loop test"""
    instcnt, mem, lcd = await run_program(dut, '(.-)@\3', timeout_ns = LCD_WAIT_TIME*10)
    assert mem[5] == 0
    assert lcd == "\3\2\1"

@tb_test()
async def test_login(dut, uid=''):
    """Executes program in login.b file"""
    file_name = '../src/login.b'
    assert os.path.isfile(file_name), "File login.b is missing"
    with open(file_name,'rt') as f:
        prog = f.read()
    assert len(prog), "File login.b doesn't contain any program"
    instcnt, mem, lcd = await run_program(dut, prog, timeout_ns = 250_000)
    lcd = lcd.lower()
    assert lcd == uid, "Invalid output"


#-------------------------------------------------------------------------------------------------------
# Uzivatelske testy
# ===========================================================================================================
# V teto casti muzete v pripade potreby vlozit jakekoliv vlastni testy.
#-------------------------------------------------------------------------------------------------------


#Odkomentujte jeden z nasledujicich radku pro zarazeni do testu
#@tb_test(skip=True) #test se nespousti automaticky, spustit lze volanim TESTCASE=test_printf make

#Odkomentujte jeden z nasledujicich radku pro zarazeni do testu
#@tb_test(skip=True) #test se nespousti automaticky, spustit lze volanim TESTCASE=test_printf make
@tb_test() #test se spousti automaticky
async def test_printf(dut):
    """Program which emulates printing of %d """

    #Priklad testu, ktery provede pozadovany program:
    #Program ocekava vstup z klavesnice, v testu je stisknuta klavesa odpovidajici hodnote 123
    prog = ',#load value and print#[>>+>+<<<-]>>>[<<<+>>>-]<<+>[<->[>++++++++++<[->-[>+>>]>[+[-<+>]>+>>]<<<<<]>[-]++++++++[<++++++>-]>[<<+>>-]>[<<+>>-]<<]>]<[->>++++++++[<++++++>-]]<[.[-]<]<@'
    enableDebug(lcd=True)
    instcnt, mem, lcd = await run_program(dut, prog, kb_data=chr(123), timeout_ns = 1_000_000)
    assert lcd == '123', "Invalid output"

@tb_test()
async def test_loop_login(dut, uid=''):
    """Print login using loops"""

    prog=
    """
    ++++++++++
    [
    >++++++++++++
    >++++++++++
    >+++++
    <<<-
    ]
    >.
    >+++++++++.
    --------.
    <------.
    ++++.
    >----.
    +++++++++.
    >--.
    .
    @
    """

    instcnt, mem, lcd = await run_program(dut, prog, timeout_ns = 250_000)
    lcd = lcd.lower()
    assert lcd == uid, "Invalid output"

@tb_test()
async def test_ignore_unknown_chars(dut):
    """Ignore unknown characters"""
    instcnt, mem, lcd = await run_program(dut, '-Q@\2', timeout_ns=5000)
    assert mem[instcnt] == 1


@tb_test()
async def test_ignore_in_nested_loops(dut):
    """Ignore unknown characters nested"""
    instcnt, mem, lcd = await run_program(dut, '+[[d[d[x[-as]d]5]8]5]+@', timeout_ns=10_000)
    assert mem[instcnt] == 1


@tb_test()
async def test_while_skip_and_clear(dut):
    """Skip while at zero value and following decrement"""
    instcnt, mem, lcd = await run_program(dut, '[+++]>[-]@\0\5', timeout_ns=100_000)
    assert mem[instcnt] == 0
    assert mem[instcnt+1] == 0
    assert mem[instcnt+2] == 0
    assert mem[instcnt+3] == 0


@tb_test()
async def test_loops_operations(dut):
    """Test operations like decrement/increment and pointer inc/dec in loops"""
    prog = """
[>>+>+<<<-]
>>>
[<<<+>>>-]
<<+>

[<->[>++++++++++<[->-[>+>>]>[+[-<+>]>+>>]<<<<<]>[-]++++++++[<++++++>-]>[<<+>>-]>[<<+>>-]<<]>]@\5"""
    instcnt, mem, lcd = await run_program(dut, prog, timeout_ns=50_000)
    assert mem[instcnt] == 5
    assert mem[instcnt+1] == 0
    assert mem[instcnt+2] == 53
    assert mem[instcnt+3] == 0


@tb_test()
async def test_skip_nested_while_loops(dut):
    """Test ce"""
    instcnt, mem, lcd = await run_program(dut, '+>[[[[[]]]]]+@', timeout_ns=50_000)
    assert mem[instcnt] == 1
    assert mem[instcnt+1] == 1
    assert mem[instcnt+2] == 0
    assert mem[instcnt+3] == 0


@tb_test()
async def test_math_with_nested_loops(dut):
    """Test multiplication using loops"""
    instcnt, mem, lcd = await run_program(dut, '++++++++++[>+++++++>[[[[[]]]]]>+++++<<<-]>++++@', timeout_ns=50_000)
    assert mem[instcnt] == 0
    assert mem[instcnt+1] == 74
    assert mem[instcnt+2] == 0
    assert mem[instcnt+3] == 50


@tb_test()
async def test_while_bracket_matching(dut):
    """Test CNT with loops"""
    instcnt, mem, lcd = await run_program(dut, '+>[]>[[]<][[]][[[]][[][[[]]]]]>+@', timeout_ns=5000)
    assert mem[instcnt] == 1
    assert mem[instcnt+1] == 0
    assert mem[instcnt+2] == 0
    assert mem[instcnt+3] == 1


@tb_test()
async def test_inp_proj1(dut):
    """Print INP-2023.proj1 with ignored blocks"""
    prog = "++++++++++[>+++++++>[]>+++++<<<-]>+++.+++++.++.>>-----.+++++.--.++.+.-----.<<++++++++++++++++++++++++++++++++.++.---.-----.>>+++.@"
    instcnt, mem, lcd = await run_program(dut, prog, timeout_ns=1_000_000)
    assert lcd == "INP-2023.proj1"


@tb_test()
async def test_inp_proj1_nested(dut):
    """Print INP-2023.proj1 s deeply nested blocks"""
    prog = "++++++++++[>+++++++>[[[[[]]]]]>+++++<<<-]>+++.+++++.++.>>-----.+++++.--.++.+.-----.<<++++++++++++++++++++++++++++++++.++.---.-----.>>+++.@"
    instcnt, mem, lcd = await run_program(dut, prog, timeout_ns=1_000_000)
    assert lcd == "INP-2023.proj1"


@tb_test()
async def test_hello_world_complex(dut):
    """Print Hello World! with nesting and redundant code"""
    prog = "++++++++++[>+++++++>++++++++++>+++>+<<<<-]>++.>+.+++++++..+++.>++.<<+++++++++++++++.>.+++.------.--------.>+.>.@"
    instcnt, mem, lcd = await run_program(dut, prog, timeout_ns=1_000_000)
    assert lcd == "Hello World!\n"

@tb_test() #test se spousti automaticky
async def division_single_digit(dut):
    """Single digit division calculator. Program created by xpalacj00 via his Soblang compiler (custom code -> brainfuck). Test created by xbalaka00."""

    #Program ocekava vstup z klavesnice ve formatu "ab", kde a, b jsou cislice reprezentujici operandy
    prog = '+[->+++++.>>---.+++.+.<--.>>.<--.<-.<-------.>+++.+++.>>.>>>>>>>>>>>>>[-]<[->+>+<<]>>[-<<+>>]+++++++[-<+++++++>]<.<<<<<<<<<<<<.<.<+<---<++>>>>>>>>+[->>>>>>>>,>++++++[-<-------->]<[->+>+<<]>>[-<<+>>]>>++++++++++[<<+<[->>>-<<-]>[>>>+<[-]<<->]>]<<<[-]<<<[-]>>>>>>>[-<<<<<<<+>>>>>>>]<<<<<<<[-<<<<<+>>>>>]<<<<<<+>[[-]<-<<<.>>>>>>[-]>>[-<<+>+>]<[->+<]>[-]>>>[-<<<+>>>]<[->+<<+>]<[->+<]>>+<[-]>[-<+>>+<]>[-<+>]<[->+<]>>>>++[<<+<[->>>-<<-]>[>>>+<[-]<<->]>]<<<[-]>>>>[-<<<<<+>>>>>]<<<<<<<<<+>>>>[[-]<<<<-<<<<<<<<<<<<<+>>>>>>>>>>>>>>>>>]<<<<[->[-<<<<<<<+>>>>>>+>]<[->+<]<<<<<+<[[-]>->>>>[->>>>>>+<<<<<+<]>[-<+>]>[->>>>>+<<<<+<]>[-<+>]>>>>>+<<[->-[>+>>]>[[-<+>]+>+>>]<<<<<]>[-]>-[-<<<<<+>>>>>]>[-<<<<+>>>>]<<<<<<<<<<[-]>[-<+>>+<]>[-<+>]<<<++++++[->++++++++<]>.<<<<<<<.>-----------.<.>>>>>>>[-]>>>[-<<<+>>+>]<[->+<]<<<++++++[->++++++++<]>.<<<<<<<.>++++++++++++++.<.>>>>>>>>>>>>>>++++++[-<++++++++>]<.<<<<<<<<<<<<<++++++++++++.------------.<<<+++++.>>--.<<-.-----.>>+++.<-.>>.>>>>>>>>>++++++[->>++++++++<<]>>.<<<<<<<<<.>]>[-<<<<<.+.<.>.<++.>++++.>.<<.<.>--.+++.<.>>>+.>>.>>]>>>>>]<<<]<]<<<<<<<<<]@\0uld :\n'
    enableDebug(lcd=False)

    # 6 / 3 = 2 rem 0
    instcnt, mem, lcd = await run_program(dut, prog, kb_data='63', timeout_ns = 1_000_000)
    assert lcd == 'zadej cislo 1: \nzadej cislo 2: \n6 / 3 = 2, zbytek 0\n', "Invalid output"

    # 9 / 5 = 1 rem 4
    instcnt, mem, lcd = await run_program(dut, prog, kb_data='95', timeout_ns = 1_000_000)
    assert lcd == 'zadej cislo 1: \nzadej cislo 2: \n9 / 5 = 1, zbytek 4\n', "Invalid output"

    # division by zero
    instcnt, mem, lcd = await run_program(dut, prog, kb_data='40', timeout_ns = 1_000_000)
    assert lcd == 'zadej cislo 1: \nzadej cislo 2: \ndeleni nulou!\n', "Invalid output"

@tb_test() #test se spousti automaticky
async def division_single_digit_round_brackets(dut):
    """Single digit division calculator. Program created by xpalacj00 via his Soblang compiler (custom code -> brainfuck). Test created by xbalaka00, edited to contain round brackets."""

    #Program ocekava vstup z klavesnice ve formatu "ab", kde a, b jsou cislice reprezentujici operandy
    prog = '+[->+++++.>>---.+++.+.<--.>>.<--.<-.<-------.>+++.+++.>>.>>>>>>>>>>>>>[-]<(->+>+<<)>>[-<<+>>]+++++++[-<+++++++>]<.<<<<<<<<<<<<.<.<+<---<++>>>>>>>>+(->>>>>>>>,>++++++[-<-------->]<[->+>+<<]>>[-<<+>>]>>++++++++++(<<+<[->>>-<<-]>[>>>+<[-]<<->]>)<<<[-]<<<[-]>>>>>>>[-<<<<<<<+>>>>>>>]<<<<<<<[-<<<<<+>>>>>]<<<<<<+>[[-]<-<<<.>>>>>>[-]>>(-<<+>+>)<[->+<]>[-]>>>[-<<<+>>>]<[->+<<+>]<[->+<]>>+<[-]>[-<+>>+<]>[-<+>]<[->+<]>>>>++[<<+<[->>>-<<-]>[>>>+<[-]<<->]>]<<<[-]>>>>[-<<<<<+>>>>>]<<<<<<<<<+>>>>[[-]<<<<-<<<<<<<<<<<<<+>>>>>>>>>>>>>>>>>]<<<<[->[-<<<<<<<+>>>>>>+>]<[->+<]<<<<<+<[[-]>->>>>[->>>>>>+<<<<<+<]>[-<+>]>[->>>>>+<<<<+<]>[-<+>]>>>>>+<<[->-[>+>>]>[[-<+>]+>+>>]<<<<<]>[-]>-[-<<<<<+>>>>>]>[-<<<<+>>>>]<<<<<<<<<<[-]>[-<+>>+<]>[-<+>]<<<++++++[->++++++++<]>.<<<<<<<.>-----------.<.>>>>>>>[-]>>>(-<<<+>>+>)<[->+<]<<<++++++[->++++++++<]>.<<<<<<<.>++++++++++++++.<.>>>>>>>>>>>>>>++++++[-<++++++++>]<.<<<<<<<<<<<<<++++++++++++.------------.<<<+++++.>>--.<<-.-----.>>+++.<-.>>.>>>>>>>>>++++++[->>++++++++<<]>>.<<<<<<<<<.>]>[-<<<<<.+.<.>.<++.>++++.>.<<.<.>--.+++.<.>>>+.>>.>>]>>>>>]<<<]<)<<<<<<<<<]@\0uld :\n'
    enableDebug(lcd=False)

    # 6 / 3 = 2 rem 0
    instcnt, mem, lcd = await run_program(dut, prog, kb_data='63', timeout_ns = 1_000_000)
    assert lcd == 'zadej cislo 1: \nzadej cislo 2: \n6 / 3 = 2, zbytek 0\n', "Invalid output"

    # 9 / 5 = 1 rem 4
    instcnt, mem, lcd = await run_program(dut, prog, kb_data='95', timeout_ns = 1_000_000)
    assert lcd == 'zadej cislo 1: \nzadej cislo 2: \n9 / 5 = 1, zbytek 4\n', "Invalid output"

    # division by zero
    instcnt, mem, lcd = await run_program(dut, prog, kb_data='40', timeout_ns = 1_000_000)
    assert lcd == 'zadej cislo 1: \nzadej cislo 2: \ndeleni nulou!\n', "Invalid output"


@tb_test()
async def test_fibonacci(dut):
    """Runs fibonacci code, taken from examples at Brainfuck co"""
    prog='+++++++++++>+>>>>++++++++++++++++++++++++++++++++++++++++++++>++++++++++++++++++++++++++++++++<<<<<<[>[>>>>>>+>+<<<<<<<-]>>>>>>>[<<<<<<<+>>>>>>>-]<[>++++++++++[-<-[>>+>+<<<-]>>>[<<<+>>>-]+<[>[-]<[-]]>[<<[>>>+<<<-]>>[-]]<<]>>>[>>+>+<<<-]>>>[<<<+>>>-]+<[>[-]<[-]]>[<<+>>[-]]<<<<<<<]>>>>>[++++++++++++++++++++++++++++++++++++++++++++++++.[-]]++++++++++<[->-<]>++++++++++++++++++++++++++++++++++++++++++++++++.[-]<<<<<<<<<<<<[>>>+>+<<<<-]>>>>[<<<<+>>>>-]<-[>>.>.<<<[-]]<<[>>+>+<<<-]>>>[<<<+>>>-]<<[<+>-]>[<+>-]<<<-]@'
    enableDebug(lcd=False)

    instcnt, mem, lcd = await run_program(dut, prog, timeout_ns = 7_000_000)
    lcd = lcd.lower()
    assert lcd == "1, 1, 2, 3, 5, 8, 13, 21, 34, 55, 89", "Invalid output"

if __name__=="__main__":
  # call the main function
  print("Run this simulation by calling make.")
  exit()
