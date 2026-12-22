package flash.events;

#if flash
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract GesturePhase(String) from String to String
{
	public var ALL = "all";
	public var BEGIN = "begin";
	public var END = "end";
	public var UPDATE = "update";
}
#else
typedef GesturePhase = openfl.events.GesturePhase;
#end
