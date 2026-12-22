package openfl.printing;

#if !flash
/**
	The PaperSize class holds the sizes of paper that the `selectPaperSize()` method
	of a PrintJob object takes.

	@see `openfl.printing.PrintJob.selectPaperSize()`
**/
@SuppressWarnings("checkstyle:FieldDocComment")
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract PaperSize(String) from String to String
{
	/**
		210 by 297 mm.
	**/
	public var A4 = "a4";

	/**
		148 by 210 mm.
	**/
	public var A5 = "a5";

	/**
		105 by 148 mm.
	**/
	public var A6 = "a6";

	/**
		A Japanese envelope of 120 by 235 mm.
	**/
	public var CHOUKEI3GOU = "choukei3gou";

	/**
		A Japanese envelope of 90 by 205 mm.
	**/
	public var CHOUKEI4GOU = "choukei4gou";

	/**
		An envelope of 4.125 by 9.5 inches.
	**/
	public var ENV_10 = "env_10";

	/**
		An envelope of 176 by 250 mm.
	**/
	public var ENV_B5 = "env_b5";

	/**
		An envelope of 162 by 229 mm.
	**/
	public var ENV_C5 = "env_c5";

	/**
		An envelope of 110 by 220 mm.
	**/
	public var ENV_DL = "env_dl";

	/**
		An envelope of 3.875 by 7.5 inches.
	**/
	public var ENV_MONARCH = "env_monarch";

	/**
		An envelope of 3.625 by 6.5 inches.
	**/
	public var ENV_PERSONAL = "env_personal";

	/**
		7.25 by 10.5 inches.
	**/
	public var EXECUTIVE = "executive";

	/**
		8.5 by 13 inches.
	**/
	public var FOLIO = "folio";

	/**
		182 by 257 mm.
	**/
	public var JIS_B5 = "jis_b5";

	/**
		8.5 by 14 inches.
	**/
	public var LEGAL = "legal";

	/**
		8.5 by 11 inches.
	**/
	public var LETTER = "letter";

	/**
		5.5 by 8.5 inches.
	**/
	public var STATEMENT = "statement";
}
#else
#if air
typedef PaperSize = flash.printing.PaperSize;
#end
#end
