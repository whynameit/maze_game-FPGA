# FPGA Maze Game

Guide the yellow player through two VGA mazes. In each level, collect the key, pass through the unlocked door, and reach the green exit.

## Run in Simple VGA Simulator

1. Download and extract the project.
2. Load the `RTL/` folder and select `maze_game` (defined in `maze_game.v`) as the top module.
3. Click **Auto Infer** to map the signals, then **Run Simulation**.
4. Press any direction button on the start screen to enter Level 1.

## Controls

| Button | Action |
| --- | --- |
| B2 | Move up |
| B3 | Move down |
| B4 | Move left |
| B5 | Move right |
| RESET | Return to the start screen from any page |

Tap a direction button to move one tile, or hold it to keep moving. After clearing Level 1, press any direction button to start Level 2. On the victory screen, press any direction button to return to the start screen.

## LED indicators

| LED | Lights up when |
| --- | --- |
| LED1 | Level 1 is in play |
| LED2 | Level 2 is in play |
| LED3 | The player holds the key during the current level |
| LED4 | The victory screen is displayed |
| LED5 | At least one direction button is held after debouncing |

## Level maps

### Level 1

![Level 1 at the starting position](images/level-1.png)

### Level 2

![Level 2 at the starting position](images/level-2.png)
