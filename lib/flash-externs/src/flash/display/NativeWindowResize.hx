package flash.display;

#if (flash && air)
// Lime's extern of this class has other values, which AIR refuses
@:native("flash.display.NativeWindowResize")
#if (haxe_ver >= 4.0) extern enum #else @:extern @:enum #end abstract NativeWindowResize(String) from String to String
{
	public var BOTTOM = "B";
	public var BOTTOM_LEFT = "BL";
	public var BOTTOM_RIGHT = "BR";
	public var LEFT = "L";
	public var NONE = "";
	public var RIGHT = "R";
	public var TOP = "T";
	public var TOP_LEFT = "TL";
	public var TOP_RIGHT = "TR";
}
#end
