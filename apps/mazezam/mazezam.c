/*
	MazezaM

	Copyright (C) 2002
	Malcolm  Tyrrell
	tyrrelmr@cs.tcd.ie

	CP/M version (C) 2004-2008
	Ventzislav  Tzvetkov
	http://drhirudo.hit.bg 

	z88dk version by Stefano Bodrato (www.z88dk.org)

	Color VT100 version with 42 levels by Anna Christina Naß <acn@acn.wtf>

	CP/M-5801 version, 2027: one color, ADM-3A codes (c/include/conio.h),
	no newline after a full line, because an ADM-3A wraps by itself,
	and MazeLine[] is large enough for the 12 lines of level 16.

	Build:

	tools/ccpm.py -o MAZEZAM.COM apps/mazezam/mazezam.c

	This code may be used and distributed under
	the terms of the GNU General Public Licence.
*/

#include <stdio.h>	// We use printf();
#include <string.h>	// strlen for the Level name centering.
#include <stdlib.h> // We use rand(); srand();
#include <conio.h>  // We use getk(), getch() and the screen.

#define LEVELS	42	// Number of Levels
#define TRUE	1
#define FALSE	0

#define PLAYER		"P"	// player symbol

unsigned int uLives,uWidth,uHeight, i, j, l, t, r, rx, lx, bCloseFlag=FALSE, Column;
		/* Global miscellaneous variables - i,j for loops and Player coordinates,
		t,r,rx,lx - for the Level build. */

const char *MazeLine[13]; // Text pointer to the Level (1 to 12 lines)
char Mazezam[200], // Storage of the level.
	PressedKey;   // Which key is pressed.
static const char *const ARGH[]={
			"ARGH!",
			"OUCH!",
			"GRRR!",
			"NOOU!",
			"NAAH!",
			"UUUF!",
			"AAAH!",
			"OUUF!",
			"PUFF!"
		};


static unsigned char Row; /* the line that PrintEnter() goes on from */

void gotogxy(int x,int y)
{
	scr_goto(x,y);
}

void ClearScreen(void)
{
	scr_clear();
	Row=0;
}

void InverseOn(void)
{
	scr_reverse(1);
}

void InverseOff(void)
{
	scr_reverse(0);
}

void PrintPlayer(void)
{
	scr_puts(PLAYER);
}

/* The next line. Not a newline: a line of 80 characters has wrapped. */
void PrintEnter(void)
{
	gotogxy(0,++Row);
}

void FillRow(void)
{

	scr_puts("::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::");

	PrintEnter();
}

void FillWall(void)
{

	scr_puts("::::::::::::::::::::::::::");

}

void FillSpace(void)
{
	scr_puts("                            ");
}

void Level(int MazeNumber)
{
	int k;
	const char *LevelName=""; // Pointer to the Level name string.

	ClearScreen();
	switch (MazeNumber)
		{
		case 1:
			LevelName="Humble Origins";uWidth=7;uHeight=2;lx=rx=1;
			MazeLine[1]=" #  #  ";
			MazeLine[2]=" #  ## ";
			break;

		case 2:
			LevelName="Easy Does It";uWidth=8;uHeight=lx=3;rx=2;
			MazeLine[1]="  #  ###";
			MazeLine[2]="  # # # ";
			MazeLine[3]=" # # #  ";
			break;

		case 3:
			LevelName="Up,  Up and Away";uWidth=5;uHeight=lx=11;rx=1;
			MazeLine[1]= "  #  ";
			MazeLine[2]= " # ##";
			MazeLine[3]= " ##  ";
			MazeLine[4]= "# #  ";
			MazeLine[5]= " # # ";
			MazeLine[6]= " ### ";
			MazeLine[7]= "# #  ";
			MazeLine[8]= " # # ";
			MazeLine[9]= " # # ";
			MazeLine[10]="# ## ";
			MazeLine[11]=" #   ";
			break;

		case 4:
			LevelName="Little  Harder";uWidth=5;uHeight=4;lx=2;rx=1;
			MazeLine[1]=" # # ";
			MazeLine[2]="  # #";
			MazeLine[3]=" #   ";
			MazeLine[4]=" ## #";
			break;

		case 5:
			LevelName="To and Fro";uWidth=13;uHeight=6;lx=rx=1;
			MazeLine[1]="   #####     ";
			MazeLine[2]="# #####  ### ";
			MazeLine[3]=" # ### ####  ";
			MazeLine[4]="# #  ####### ";
			MazeLine[5]=" ### #   ##  ";
			MazeLine[6]="# # # ##  #  ";
			break;

		case 6:
			LevelName="Loop-de-Loop";uWidth=14;uHeight=4;lx=2;rx=4;
			MazeLine[1]=" ##### ## ##  ";
			MazeLine[2]="   ##  ##  ## ";
			MazeLine[3]="##  # ## ###  ";
			MazeLine[4]="   ########  #";
			break;

		case 7:
			LevelName="Somehow Easy";uWidth=5;uHeight=rx=3;lx=1;
			MazeLine[1]="  ## ";
			MazeLine[2]=" #   ";
			MazeLine[3]=" # ##";
			break;

		case 8:
			LevelName="Be Prepared";uWidth=7;uHeight=6;lx=5;rx=3;
			MazeLine[1]="   #   ";
			MazeLine[2]=" ####  ";
			MazeLine[3]=" ### ##";
			MazeLine[4]=" # # # ";
			MazeLine[5]=" # ##  ";
			MazeLine[6]="# ##   ";
			break;

		case 9:
			LevelName="Two  Front Doors";uWidth=16;uHeight=rx=7;lx=1;
			MazeLine[1]="       #######  ";
			MazeLine[2]="  #### #### # # ";
			MazeLine[3]="## ## ###### # #";
			MazeLine[4]="##     # #      ";
			MazeLine[5]="  ############# ";
			MazeLine[6]=" # ##    # ###  ";
			MazeLine[7]="  #   ###     ##";
			break;

		case 10:
			LevelName="Through, through";uWidth=15;uHeight=4;lx=3;rx=1;
			MazeLine[1]=" ####  ####  ##";
			MazeLine[2]=" # ## ## # ##  ";
			MazeLine[3]=" # ## #### ##  ";
			MazeLine[4]=" # ##  ####  # ";
			break;

		case 11:
			LevelName="Double Cross";uWidth=9;uHeight=lx=7;rx=3;
			MazeLine[1]=" #  #### ";
			MazeLine[2]=" #  # ## ";
			MazeLine[3]=" # #### #";
			MazeLine[4]="# ##  #  ";
			MazeLine[5]="  #   ###";
			MazeLine[6]=" ######  ";
			MazeLine[7]="  #      ";
			break;

		case 12:
			LevelName="Inside Out";uWidth=14;uHeight=10;lx=8;rx=1;
			MazeLine[1]= "            # ";
			MazeLine[2]= " ##########  #";
			MazeLine[3]= " ###       ## ";
			MazeLine[4]= " # ######## # ";
			MazeLine[5]= " ### ###  ### ";
			MazeLine[6]= " ###   #  ### ";
			MazeLine[7]= " # ####### ## ";
			MazeLine[8]= " # # #    ### ";
			MazeLine[9]= " ############ ";
			MazeLine[10]="              ";
			break;

		case 13:
			LevelName="Hidden corridor ";uWidth=12;uHeight=10;lx=4;rx=1;
			MazeLine[1]= " ## # # ### ";
			MazeLine[2]= " #   ##   # ";
			MazeLine[3]= "  ##  #  ## ";
			MazeLine[4]= " ########   ";
			MazeLine[5]= " #    # ##  ";
			MazeLine[6]= "# ## # # #  ";
			MazeLine[7]= " ####### # #";
			MazeLine[8]= "  ###### #  ";
			MazeLine[9]= " # # # # ## ";
			MazeLine[10]="# # # # #   ";
			break;

		case 14:
			LevelName="First Principles";uWidth=5;uHeight=2;lx=2;rx=1;
			MazeLine[1]=" # # ";
			MazeLine[2]=" #   ";
			break;

		case 15:
			LevelName="Baby Steps";uWidth=7;uHeight=3;lx=1;rx=2;
			MazeLine[1]=" ##  ##";
			MazeLine[2]=" # # # ";
			MazeLine[3]=" ## #  ";
			break;

		case 16:
			LevelName="Conway's Game Of Death";uWidth=14;uHeight=12;lx=12;rx=3;
			MazeLine[1]= "  ##      ## #";
			MazeLine[2]= "   ##   ##   #";
			MazeLine[3]= "#  # # # #  # ";
			MazeLine[4]= "### ## ## ####";
			MazeLine[5]= " # # # # # #  ";
			MazeLine[6]= "  ###   ###   ";
			MazeLine[7]= "  ###   ###   ";
			MazeLine[8]= " # # # # # #  ";
			MazeLine[9]= "### ## ## ### ";
			MazeLine[10]="#  # ### #  # ";
			MazeLine[11]="   ##   ##    ";
			MazeLine[12]="  ##      ##  ";
			break;

		case 17:
			LevelName="Opening Gambit";uWidth=7;uHeight=4;lx=2;rx=3;
			MazeLine[1]="  # #  ";
			MazeLine[2]=" ## ## ";
			MazeLine[3]=" # # # ";
			MazeLine[4]="# ###  ";
			break;

		case 18:
			LevelName="Collatz";uWidth=17;uHeight=5;lx=4;rx=5;
			MazeLine[1]="### #   #  #  #  ";
			MazeLine[2]="  # ##  #  # ##  ";
			MazeLine[3]="### # # # ### #  ";
			MazeLine[4]="  # #  ##  #  #  ";
			MazeLine[5]="### #   #  # ### ";
			break;

		case 19:
			LevelName="Fishcake";uWidth=10;uHeight=7;lx=2;rx=7;
			MazeLine[1]=" ## ### # ";
			MazeLine[2]=" ##  # #  ";
			MazeLine[3]="# #####   ";
			MazeLine[4]="  # ###  #";
			MazeLine[5]="# # # # # ";
			MazeLine[6]=" # ##  ## ";
			MazeLine[7]="  #####  #";
			break;

		case 20:
			LevelName="Ego";uWidth=12;uHeight=5;lx=5;rx=5;
			MazeLine[1]=" #  # #  #  ";
			MazeLine[2]=" # #  #  ## ";
			MazeLine[3]=" ##   #  # #";
			MazeLine[4]=" # #   ##  #";
			MazeLine[5]=" #  #  ##  #";
			break;

		case 21:
			LevelName="Little Rascal";uWidth=5;uHeight=4;lx=4;rx=4;
			MazeLine[1]=" #   ";
			MazeLine[2]=" # ##";
			MazeLine[3]=" # # ";
			MazeLine[4]=" #  #";
			break;

		case 22:
			LevelName="Leap Frog";uWidth=7;uHeight=4;lx=1;rx=4;
			MazeLine[1]=" # # # ";
			MazeLine[2]="# ###  ";
			MazeLine[3]=" # # ##";
			MazeLine[4]=" #  #  ";
			break;

		case 23:
			LevelName="Shuttles";uWidth=7;uHeight=5;lx=1;rx=5;
			MazeLine[1]="  ### #";
			MazeLine[2]="  # #  ";
			MazeLine[3]="  # ###";
			MazeLine[4]="# # # #";
			MazeLine[5]="  #  # ";
			break;

		case 24:
			LevelName="The Nudge";uWidth=8;uHeight=3;lx=3;rx=3;
			MazeLine[1]="# #     ";
			MazeLine[2]="  # # ##";
			MazeLine[3]=" ## ### ";
			break;

		case 25:
			LevelName="A Dog On A Plinth";uWidth=8;uHeight=9;lx=9;rx=9;
			MazeLine[1]=" ##    #";
			MazeLine[2]=" ##     ";
			MazeLine[3]="   ### #";
			MazeLine[4]="   #### ";
			MazeLine[5]="   #### ";
			MazeLine[6]="    # ##";
			MazeLine[7]="    #  #";
			MazeLine[8]="    #  #";
			MazeLine[9]="   #### ";
			break;

		case 26:
			LevelName="The Pit";uWidth=5;uHeight=10;lx=1;rx=1;
			MazeLine[1]= " # # ";
			MazeLine[2]= "# #  ";
			MazeLine[3]= " # ##";
			MazeLine[4]= "  ## ";
			MazeLine[5]= " # # ";
			MazeLine[6]= "  ## ";
			MazeLine[7]= "# ## ";
			MazeLine[8]= " #  #";
			MazeLine[9]= "  # #";
			MazeLine[10]="  ## ";
			break;

		case 27:
			LevelName="Duck Commander";uWidth=7;uHeight=8;lx=8;rx=1;
			MazeLine[1]="  ##   ";
			MazeLine[2]="  # ###";
			MazeLine[3]="# #### ";
			MazeLine[4]="# #  # ";
			MazeLine[5]="   ##  ";
			MazeLine[6]="# # #  ";
			MazeLine[7]=" # ## #";
			MazeLine[8]="  #  # ";
			break;

		case 28:
			LevelName="Nudge-nudge";uWidth=7;uHeight=4;lx=2;rx=2;
			MazeLine[1]=" ## ## ";
			MazeLine[2]=" # # # ";
			MazeLine[3]=" # ### ";
			MazeLine[4]="   ##  ";
			break;

		case 29:
			LevelName="Ragged Rascle";uWidth=6;uHeight=5;lx=4;rx=2;
			MazeLine[1]=" #    ";
			MazeLine[2]=" ##  #";
			MazeLine[3]=" ## # ";
			MazeLine[4]=" # ###";
			MazeLine[5]="  #   ";
			break;

		case 30:
			LevelName="Knot Theory";uWidth=6;uHeight=6;lx=1;rx=6;
			MazeLine[1]="  # # ";
			MazeLine[2]="# # # ";
			MazeLine[3]="  # # ";
			MazeLine[4]="# ##  ";
			MazeLine[5]="# ##  ";
			MazeLine[6]="  # ##";
			break;

		case 31:
			LevelName="Rack and Pinion";uWidth=10;uHeight=4;lx=1;rx=3;
			MazeLine[1]="  ## # #  ";
			MazeLine[2]="### # ##  ";
			MazeLine[3]=" ##  # # #";
			MazeLine[4]="## ### #  ";
			break;

		case 32:
			LevelName="Blue Meanie";uWidth=7;uHeight=4;lx=1;rx=4;
			MazeLine[1]=" ## #  ";
			MazeLine[2]=" #  # #";
			MazeLine[3]="# ###  ";
			MazeLine[4]="  #  # ";
			break;

		case 33:
			LevelName="Great Things";uWidth=7;uHeight=4;lx=3;rx=4;
			MazeLine[1]=" # #   ";
			MazeLine[2]=" ## ## ";
			MazeLine[3]="  # # #";
			MazeLine[4]=" #  ###";
			break;

		case 34:
			LevelName="Just Enough";uWidth=8;uHeight=5;lx=3;rx=3;
			MazeLine[1]="# # ##  ";
			MazeLine[2]="## # ## ";
			MazeLine[3]="   # # #";
			MazeLine[4]="# ####  ";
			MazeLine[5]="   # #  ";
			break;

		case 35:
			LevelName="The Secret Staircase";uWidth=11;uHeight=4;lx=1;rx=3;
			MazeLine[1]=" ### ##    ";
			MazeLine[2]=" ##  ## # #";
			MazeLine[3]="#  #### ## ";
			MazeLine[4]="# ##       ";
			break;

		case 36:
			LevelName="Clear The Way";uWidth=8;uHeight=5;lx=4;rx=2;
			MazeLine[1]="  #  ###";
			MazeLine[2]="   ##  #";
			MazeLine[3]=" # ### #";
			MazeLine[4]=" # # ## ";
			MazeLine[5]=" #  # ##";
			break;

		case 37:
			LevelName="A Mismatch Made In Heaven";uWidth=9;uHeight=4;lx=4;rx=1;
			MazeLine[1]=" #   #   ";
			MazeLine[2]="## ####  ";
			MazeLine[3]="### ##   ";
			MazeLine[4]=" # #     ";
			break;

		case 38:
			LevelName="Zen Garden";uWidth=7;uHeight=6;lx=1;rx=1;
			MazeLine[1]=" #  ## ";
			MazeLine[2]=" # ##  ";
			MazeLine[3]="#### # ";
			MazeLine[4]="   # ##";
			MazeLine[5]="# #### ";
			MazeLine[6]="       ";
			break;

		case 39:
			LevelName="The Wumpus Room";uWidth=18;uHeight=5;lx=1;rx=5;
			MazeLine[1]="  #### ### ### #  ";
			MazeLine[2]="## # #  ### ### # ";
			MazeLine[3]=" ## ## #### ####  ";
			MazeLine[4]="#### ## ###  ## # ";
			MazeLine[5]="  # #   ## # ##  #";
			break;

		case 40:
			LevelName="Double Decker";uWidth=9;uHeight=7;lx=2;rx=5;
			MazeLine[1]=" #  ##   ";
			MazeLine[2]=" ## # # #";
			MazeLine[3]="# # ##   ";
			MazeLine[4]=" ########";
			MazeLine[5]="  # #### ";
			MazeLine[6]="# ##  #  ";
			MazeLine[7]=" # ###   ";
			break;

		case 41:
			LevelName="Back to Front";uWidth=11;uHeight=10;lx=1;rx=10;
			MazeLine[1]= "           ";
			MazeLine[2]= "########## ";
			MazeLine[3]= "### ####   ";
			MazeLine[4]= "# # ## #   ";
			MazeLine[5]= "    # #### ";
			MazeLine[6]= "##### ##   ";
			MazeLine[7]= " ### ## ## ";
			MazeLine[8]= "    ##  ###";
			MazeLine[9]= " ##########";
			MazeLine[10]="           ";
			break;

		case 42:
			LevelName="The Beast";uWidth=10;uHeight=7;lx=1;rx=1;
			MazeLine[1]=" # ## #   ";
			MazeLine[2]="# # ### ##";
			MazeLine[3]="  # # #   ";
			MazeLine[4]=" ## ## ###";
			MazeLine[5]="  # # # # ";
			MazeLine[6]=" ## # ### ";
			MazeLine[7]="  # ### # ";
			break;

		default:
			ClearScreen();
			gotogxy(9,7);
			scr_puts("Congratulations!");
			gotogxy(2,8);
			scr_puts("You've completed the MazezaM");
			gotogxy(12,10);
			InverseOn();
			scr_puts("Well Done!");
			InverseOff();
			bCloseFlag=TRUE;
			getch();
			break;
		}

	if (bCloseFlag) return;

	for (i=1;i<uHeight+1;i++) strcpy(&Mazezam[i*uWidth],MazeLine[i]); // Copy the Level Data.

	l=((80-uWidth)/2);
	t=((22-uHeight)/2);
	r=80-l-uWidth;
 scr_puts(":::");
	scr_puts("  Level ");
	if (MazeNumber<10) printf("0%d  ",MazeNumber);
	else printf("%d  ",MazeNumber);
 scr_puts("::::::::::::::::::::::::::::::::::::::::::::::::::");
	scr_puts("  Lives ");
	if (uLives<10) printf("0%d",uLives);
	else printf("%d",uLives);
 scr_puts("  "); scr_puts(":::"); PrintEnter();


	for (i=1;i!=t+1;i++) FillRow();

	for (i=1;i!=uHeight+1;i++)
	{
		if (i==lx) for (k=0;k!=l;k++) {   scr_puts("_"); }
		if (i!=lx) for (k=0;k!=l;k++) { scr_puts(":"); }
 scr_puts(MazeLine[i]); // Print the Level line.
		if (i==rx) for (k=0;k!=r;k++) {   scr_puts("_"); }
		if (i!=rx) for (k=0;k!=r;k++) { scr_puts(":"); }
		PrintEnter();
	}

 for (i=t+uHeight+1;i!=22;i++) FillRow();
	j=strlen(LevelName);
 for (k=0;k!=((78-j)/2);k++) scr_puts(":");
	InverseOn();
	scr_puts(" "); scr_puts(LevelName); scr_puts(" ");
	InverseOff();
 for (k=0;k!=((78-j)/2);k++) scr_puts(":");
	PrintEnter();

	for (i=0;i!=l;i++)
	{
		gotogxy(i+1,t+lx);
		PrintPlayer(); //Start animation
		gotogxy(i,t+lx);

		scr_puts("_"); // Fill after
	}

	gotogxy(l-1,t+lx);
 scr_puts("O");
	PrintPlayer();
	i=lx;
	j=1;
}

void Title(void)
{
	unsigned int seed=0; // for random seed initialization

	ClearScreen();
	gotogxy(0,2);
	FillRow();
	FillWall();
	scr_puts("        M"); scr_puts(" a"); scr_puts(" z");
 scr_puts(" e"); scr_puts(" z"); scr_puts(" a");
 scr_puts(" M       ");
	FillWall(); PrintEnter();
    FillRow();
	FillWall(); FillSpace(); FillWall(); PrintEnter();
	FillWall(); scr_puts(" CPM version (C) 2004-08 by "); FillWall(); PrintEnter();
	FillWall(); scr_puts("     Ventzislav Tzvetkov    "); FillWall(); PrintEnter();
	FillWall(); scr_puts("  42 levels    (C) 2020 by  "); FillWall(); PrintEnter();
	FillWall(); scr_puts("     Anna Christina Nass    "); FillWall(); PrintEnter();
	FillWall(); FillSpace(); FillWall(); PrintEnter();
	FillWall(); FillSpace(); FillWall(); PrintEnter();
    FillRow();
	PrintEnter();
	PrintEnter();	
	scr_puts("  Keys:    8 ^         r - retry level"); PrintEnter();
	scr_puts("             |         q - quit"); PrintEnter();
	scr_puts("        4 <--+--> 6  "); PrintEnter();
	scr_puts("             |"); PrintEnter();
	scr_puts("             v 2       Press SPACE to start"); PrintEnter();
    scr_puts(" (or use WASD keys)"); PrintEnter();

	uLives=3;
	Column=40;
	for (;;)
	{
		gotogxy(Column,11);
		PrintPlayer();
		PressedKey=getk();
		seed++;

		if (PressedKey==' ') break;
		if (PressedKey=='Q' || PressedKey=='q')
			{
			bCloseFlag=TRUE;
			break;
			}
		if (PressedKey=='6' || PressedKey=='d' || PressedKey=='D')
			{
			gotogxy(Column,11);
			Column+=(Column<53 ? 1 : 0);
			scr_puts(" ");
			}
		if (PressedKey=='4' || PressedKey=='a' || PressedKey=='A')
			{
			gotogxy(Column,11);
			Column-=(Column>26 ? 1 : 0);
			scr_puts(" ");
			}
 	}
	srand(seed);
}


int main(void)
{
	int Mazeno,Loop;

	for (;;)
	{
		Title();
		Mazeno=1;
		if (bCloseFlag) break;
		Level(Mazeno); 

		for(;;)
		{
			PressedKey=getch();

			// restart level
			if (PressedKey=='R' || PressedKey=='r')
			{
				uLives--;
				if (uLives<1) PressedKey='q';
		 		else
				{
				gotogxy(l+j-3,t+i-1);
				InverseOn();
				scr_puts(ARGH[rand()%9]);
				InverseOff();
				getch();
				Level(Mazeno);
				}
			}

			// quit
			if (PressedKey=='Q' || PressedKey=='q')
			{
				gotogxy(35,10);
				InverseOn();
				scr_puts("GAME OVER!");
				InverseOff();
				getch();
				bCloseFlag=TRUE;
				break;
   			}

			// right - level cleared
			if ((PressedKey=='6' || PressedKey=='D' || PressedKey=='d') && (i==rx && j==uWidth))
			{
				gotogxy(l+j-1,t+i);
				scr_puts(" ");
				for (i=l+uWidth;i!=80;i++)
				{
					gotogxy(i,t+rx);
					PrintPlayer();
					gotogxy(i,t+rx);
 scr_puts("_");
				}
				InverseOn();
				i=t+rx;
				switch (rand()%6)
				{
				case 0:
					gotogxy(13,i);
					scr_puts("Hurray!");
					break;

				case 1:
					gotogxy(13,i);
					scr_puts("Hurrah!");
					break;

				case 2:
					gotogxy(16,i);
					scr_puts("Yes!");
					break;

				case 3:
					gotogxy(14,i);
					scr_puts("Great!");
					break;

				case 4:
					gotogxy(12,i);
					scr_puts("Yee-hah!");
					break;

				default:
					gotogxy(16,i);
					scr_puts("Yay!");
				}
				InverseOff();
				getch();
				uLives++;
				Level(++Mazeno);
				PressedKey=0;
			}

			// right
			if ((PressedKey=='6' || PressedKey=='D' || PressedKey=='d') && j<uWidth)
				if ((Mazezam[i*uWidth+j])==' ')
				{
					gotogxy(l+j-1,t+i);
					scr_puts(" ");
					j++;
					gotogxy(l+j-1,t+i);
					PrintPlayer();
				} 
				else
					if (Mazezam[(i*uWidth)+uWidth-1]==' ')
					{
						j++;
						for (Loop=uWidth-1;Loop>0;Loop--)
							Mazezam[(i*uWidth)+Loop]=Mazezam[(i*uWidth)+Loop-1];
						Mazezam[i*uWidth]=' ';
						gotogxy(l,t+i);
						for (Loop=0;Loop<uWidth;Loop++)
						{

							scr_putc(Mazezam[i*uWidth+Loop]);

						}
						gotogxy(l+j-1,t+i);
						PrintPlayer();
					}

			// left
			if ((PressedKey=='4' || PressedKey=='A' || PressedKey=='a') && j>1)
				if (Mazezam[(i*uWidth)+j-2]==' ')
				{
					gotogxy(l+j-1,t+i);
					scr_puts(" ");
					j--;
					gotogxy(l+j-1,t+i);
					PrintPlayer();
				}
				else
					if (Mazezam[i*uWidth]==' ')
					{
						j--;
						for (Loop=1;Loop!=uWidth;Loop++)
							Mazezam[(i*uWidth)+Loop-1]=Mazezam[(i*uWidth)+Loop];
						Mazezam[(i*uWidth)+uWidth-1]=' ';
						gotogxy(l,t+i);
						for (Loop=0;Loop<uWidth;Loop++) 
						{

							scr_putc(Mazezam[i*uWidth+Loop]);

						}
						gotogxy(l+j-1,t+i);
						PrintPlayer();
					}

			// down
			if ((PressedKey=='2' || PressedKey=='S' || PressedKey=='s') && i<uHeight)
				if (Mazezam[((i+1)*uWidth)+j-1]==' ')
				{
					gotogxy(l+j-1,t+i);
					scr_puts(" ");
					i++;
					gotogxy(l+j-1,t+i);
					PrintPlayer();
				}

			// up
			if ((PressedKey=='8' || PressedKey=='W' || PressedKey=='w') && i>1)
				if (Mazezam[((i-1)*uWidth)+j-1]==' ')
				{
					gotogxy(l+j-1,t+i);
					scr_puts(" ");
					i--;
					gotogxy(l+j-1,t+i);
					PrintPlayer();
				}

			PressedKey=0;
			if (bCloseFlag) break;
		}
		if (bCloseFlag) break;
	}
	ClearScreen();

	return 0;
}
