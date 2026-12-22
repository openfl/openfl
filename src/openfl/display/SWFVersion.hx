package openfl.display;

#if !flash
/**
	The SWFVersion class is an enumeration of the SWF file versions that the
	`swfVersion` property of the LoaderInfo class can be compared with. Later
	versions have no name here, as in the Flash runtimes: Flash Player 32's is
	43.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract SWFVersion(UInt) from UInt to UInt
{
	/**
		SWF file format version 1.0.
	**/
	public var FLASH1 = 1;

	/**
		SWF file format version 2.0.
	**/
	public var FLASH2 = 2;

	/**
		SWF file format version 3.0.
	**/
	public var FLASH3 = 3;

	/**
		SWF file format version 4.0.
	**/
	public var FLASH4 = 4;

	/**
		SWF file format version 5.0.
	**/
	public var FLASH5 = 5;

	/**
		SWF file format version 6.0.
	**/
	public var FLASH6 = 6;

	/**
		SWF file format version 7.0.
	**/
	public var FLASH7 = 7;

	/**
		SWF file format version 8.0.
	**/
	public var FLASH8 = 8;

	/**
		SWF file format version 9.0.
	**/
	public var FLASH9 = 9;

	/**
		SWF file format version 10.0.
	**/
	public var FLASH10 = 10;

	/**
		SWF file format version 11.0.
	**/
	public var FLASH11 = 11;

	/**
		SWF file format version 12.0.
	**/
	public var FLASH12 = 12;
}
#else
typedef SWFVersion = flash.display.SWFVersion;
#end
