package flash.display3D;

#if flash
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract Context3DFillMode(String) from String to String
{
	public var SOLID = "solid";
	public var WIREFRAME = "wireframe";
}
#else
typedef Context3DFillMode = openfl.display3D.Context3DFillMode;
#end
