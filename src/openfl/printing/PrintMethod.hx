package openfl.printing;

#if !flash
/**
	The PrintMethod class holds the values of the `printMethod` property of a
	PrintJobOptions object.

	@see `openfl.printing.PrintJobOptions.printMethod`
**/
@SuppressWarnings("checkstyle:FieldDocComment")
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract PrintMethod(String) from String to String
{
	/**
		The runtime chooses between bitmap and vector printing.
	**/
	public var AUTO = "auto";

	/**
		The page is printed as a bitmap.
	**/
	public var BITMAP = "bitmap";

	/**
		The page is printed as vectors.
	**/
	public var VECTOR = "vector";
}
#else
#if air
typedef PrintMethod = flash.printing.PrintMethod;
#end
#end
