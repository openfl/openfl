package openfl.accessibility;

#if !flash
/**
	The AccessibilityProperties class lets you control what a screen reader or
	other accessibility aid presents of a display object. To attach an
	AccessibilityProperties object to a display object, use its
	`accessibilityProperties` property, and call
	`Accessibility.updateProperties()` after changes.

	_OpenFL target support:_ OpenFL has no connection to screen readers, so the
	properties hold their values and nothing reads them.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class AccessibilityProperties
{
	/**
		A description of the display object for the screen reader. Use it where
		more has to be said than the name does.
	**/
	public var description:String;

	/**
		If `true`, the children of the display object are not presented to the
		screen reader: the object stands for all of them.
	**/
	public var forceSimple:Bool;

	/**
		The name of the display object as the screen reader presents it. Do not
		confuse it with the `name` property of the DisplayObject.
	**/
	public var name:String;

	/**
		If `true`, the screen reader is not given a text that is near the
		object as its name.
	**/
	public var noAutoLabeling:Bool;

	/**
		The keyboard shortcut of the display object, such as "Control+A". It
		is told to the user, but does not make the shortcut work.
	**/
	public var shortcut:String;

	/**
		If `true`, the display object is not presented to the screen reader.
	**/
	public var silent:Bool;

	/**
		Creates a new AccessibilityProperties object.
	**/
	public function new()
	{
		description = "";
		forceSimple = false;
		name = "";
		noAutoLabeling = false;
		shortcut = "";
		silent = false;
	}
}
#else
typedef AccessibilityProperties = flash.accessibility.AccessibilityProperties;
#end
