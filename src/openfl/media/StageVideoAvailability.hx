package openfl.media;

#if !flash
#if !openfljs
/**
	The StageVideoAvailability class is an enumeration of the values of the
	`StageVideoAvailabilityEvent.availability` property.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract StageVideoAvailability(Null<Int>)
{
	/**
		The stage has StageVideo objects to use.
	**/
	public var AVAILABLE = 0;

	/**
		The stage has no StageVideo objects to use.
	**/
	public var UNAVAILABLE = 1;

	@:from private static function fromString(value:String):StageVideoAvailability
	{
		return switch (value)
		{
			case "available": AVAILABLE;
			case "unavailable": UNAVAILABLE;
			default: null;
		}
	}

	@:to private function toString():String
	{
		return switch (cast this : StageVideoAvailability)
		{
			case StageVideoAvailability.AVAILABLE: "available";
			case StageVideoAvailability.UNAVAILABLE: "unavailable";
			default: null;
		}
	}
}
#else
@SuppressWarnings("checkstyle:FieldDocComment") #if (haxe_ver >= 4.0) enum #else @:enum #end abstract StageVideoAvailability(String) from String to String
{
	public var AVAILABLE = "available";
	public var UNAVAILABLE = "unavailable";
}
#end
#else
typedef StageVideoAvailability = flash.media.StageVideoAvailability;
#end
