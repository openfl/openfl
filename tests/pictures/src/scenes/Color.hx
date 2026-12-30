package scenes;

/**
	A color in a list, which has to be exact there: Flash takes `UInt`, and OpenFL `Int`.
**/
typedef Color = #if flash UInt #else Int #end;
