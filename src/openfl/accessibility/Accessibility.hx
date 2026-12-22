package openfl.accessibility;

#if !flash
import openfl.display.DisplayObject;
import openfl.errors.TypeError;

/**
	The Accessibility class manages communication with screen readers. Screen
	readers are a type of assistive technology for visually impaired users that
	provides an audio version of screen content.

	The properties of the AccessibilityProperties class say what a screen
	reader is to tell about a display object.

	_OpenFL target support:_ OpenFL has no connection to screen readers, so
	`active` is always `false` and the methods do nothing, as they do in the
	Flash runtimes where no screen reader runs.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class Accessibility
{
	/**
		Indicates whether a screen reader is active and the application is
		communicating with it. Use it to make the application behave
		differently for the user of a screen reader.
	**/
	public static var active(default, null):Bool = false;

	@:noCompletion private function new() {}

	/**
		Sends an event to the Microsoft Active Accessibility API, so that a
		screen reader learns that something about an object has changed.

		@param source    The DisplayObject that the event is about.
		@param childID   The number of the element of the object, or 0 for the
						 object itself.
		@param eventType The type of the event, as the Microsoft Active
						 Accessibility API numbers it.
		@param nonHTML   Whether the event is a standard one that a screen
						 reader handles even in a web page.
		@throws TypeError The source is `null` (#2007).
	**/
	public static function sendEvent(source:DisplayObject, childID:UInt, eventType:UInt, nonHTML:Bool = false):Void
	{
		if (source == null) throw new TypeError("Error #2007: Parameter source must be non-null.", 2007);
	}

	/**
		Makes screen readers read the changes of the
		`accessibilityProperties` properties of display objects. Call it after
		one or more changes, as they take no effect before.
	**/
	public static function updateProperties():Void {}
}
#else
typedef Accessibility = flash.accessibility.Accessibility;
#end
