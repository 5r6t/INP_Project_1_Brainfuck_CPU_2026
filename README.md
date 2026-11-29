# Simple 8-bit CPU (BrainFuck interpreter)
## Assignment
Implement a CPU capable of executing instructions from extended Brainfuck programming language. [See more](assignment.pdf).
## Screenshot
![State of CPU when processing last two characters](login.png)
## Log output
```bash
**************************************************************************************************
** TEST                                      STATUS  SIM TIME (ns)  REAL TIME (s)  RATIO (ns/s) **
**************************************************************************************************
** cpu.test_reset                             PASS          51.00           0.00      17725.35  **
** cpu.test_init                              PASS         110.00           0.01      14824.20  **
** cpu.test_increment                         PASS         290.00           0.01      21050.28  **
** cpu.test_decrement                         PASS         290.00           0.01      22102.96  **
** cpu.test_move                              PASS         220.00           0.01      21054.78  **
** cpu.test_print                             PASS        1230.00           0.04      33516.07  **
** cpu.test_input                             PASS        2500.00           0.08      30241.34  **
** cpu.test_while_loop                        PASS        1370.00           0.04      32539.95  **
** cpu.test_do_loop                           PASS        1360.00           0.04      32730.21  **
** cpu.test_login_xmervaj00                   PASS        5010.00           0.16      32089.76  **
** cpu.test_printf                            PASS      252510.00           8.11      31122.25  **
** cpu.test_loop_login_xmervaj00              PASS       20140.00           0.67      30071.58  **
** cpu.test_ignore_unknown_chars              PASS         210.00           0.01      18816.98  **
** cpu.test_ignore_in_nested_loops            PASS        1250.00           0.06      21872.22  **
** cpu.test_while_skip_and_clear              PASS         890.00           0.03      25641.25  **
** cpu.test_loops_operations                  PASS       16680.00           0.55      30199.22  **
** cpu.test_skip_nested_while_loops           PASS         750.00           0.03      26072.74  **
** cpu.test_math_with_nested_loops            PASS       11760.00           0.39      30318.31  **
** cpu.test_while_bracket_matching            PASS        1670.00           0.06      27586.39  **
** cpu.test_inp_proj1                         PASS       18920.00           0.60      31526.30  **
** cpu.test_inp_proj1_nested                  PASS       21080.00           0.67      31663.81  **
** cpu.test_hello_world_complex               PASS       20830.00           0.66      31549.58  **
** cpu.division_single_digit                  PASS      449860.00          15.52      28986.63  **
** cpu.division_single_digit_round_brackets   PASS      878620.00          29.98      29305.70  **
** cpu.test_fibonacci                         PASS     5636490.00         153.38      36747.80  **
**************************************************************************************************
** TESTS=25 PASS=25 FAIL=0 SKIP=0                      7344091.00         211.86      34664.38  **
**************************************************************************************************
```
## Note
File [`cpu.py`](cpu.py) was supplied with the assignment, only the user tests were appended. So was [`example_login.b`](example_login.b), with no changes necessary.
## Evaluation
```
login.b: 3b
number of instruction: 39, that is 28 more than the least compact solution.
login.png: 3b
cpu.vhd: 17b
simple loops: 5b
nested loops: 6b 
```
Final result: 23/23 points
## License
This project is licensed under the GNU General Public License v3.0 or later.

See the [LICENSE](LICENSE) file for details.

Copyright (C) 2026 Jaroslav Mervart
