package openfl.accessibility;

#if !flash
import openfl.errors.Error;
import openfl.geom.Rectangle;

/**
	The AccessibilityImplementation class is the base class for the
	accessibility of components. A subclass overrides the methods, which are
	those of the IAccessible interface of the Microsoft Active Accessibility
	API, and is assigned to the `accessibilityImplementation` property of an
	InteractiveObject.

	A `childID` is 0 for the component itself, and otherwise the number of one
	of its elements, such as an item of a list.

	_OpenFL target support:_ OpenFL has no connection to screen readers, so it
	calls none of the methods.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
#if cpp
// C's errno is a macro, which would be put in the place of the field's name
@:headerCode("#undef errno")
#end
class AccessibilityImplementation
{
	/**
		The number of the last error, which an override can set for what it
		does not support.
	**/
	#if hlc
	// C's errno is a macro, which would be put in the place of the field's name
	@:native("errorNumber")
	#end
	public var errno:UInt;

	/**
		If `true`, the implementation says nothing, and the screen reader is
		given what the runtime finds itself.
	**/
	public var stub:Bool;

	/**
		Creates a new AccessibilityImplementation object. The class is meant to
		be the base of others.
	**/
	public function new()
	{
		errno = 0;
		stub = false;
	}

	/**
		Performs the default action of the component or of one of its elements.
	**/
	public function accDoDefaultAction(childID:UInt):Void {}

	/**
		Returns the place of the component or of one of its elements: a
		DisplayObject or a Rectangle.
	**/
	@SuppressWarnings("checkstyle:Dynamic")
	public function accLocation(childID:UInt):Dynamic
	{
		return null;
	}

	/**
		Changes what is selected or has the focus.
	**/
	public function accSelect(operation:UInt, childID:UInt):Void {}

	/**
		Returns the default action of the component or of one of its elements.
	**/
	public function get_accDefaultAction(childID:UInt):String
	{
		return null;
	}

	/**
		Returns the number of the element that has the focus, or 0.
	**/
	public function get_accFocus():UInt
	{
		return 0;
	}

	/**
		Returns the name of the component or of one of its elements.
	**/
	public function get_accName(childID:UInt):String
	{
		return null;
	}

	/**
		Returns the role of the component or of one of its elements, as the
		Microsoft Active Accessibility API numbers it. A subclass has to
		override it.

		@throws Error It is not overridden (#2143).
	**/
	public function get_accRole(childID:UInt):UInt
	{
		throw new Error("Error #2143: AccessibilityImplementation.get_accRole() must be overridden from its default.", 2143);
	}

	/**
		Returns the numbers of the elements that are selected.
	**/
	@SuppressWarnings("checkstyle:Dynamic")
	public function get_accSelection():Array<Dynamic>
	{
		return null;
	}

	/**
		Returns the state of the component or of one of its elements, as the
		Microsoft Active Accessibility API numbers it. A subclass has to
		override it.

		@throws Error It is not overridden (#2144).
	**/
	public function get_accState(childID:UInt):UInt
	{
		throw new Error("Error #2144: AccessibilityImplementation.get_accState() must be overridden from its default.", 2144);
	}

	/**
		Returns the value of the component or of one of its elements.
	**/
	public function get_accValue(childID:UInt):String
	{
		return null;
	}

	/**
		Returns the numbers of the elements.
	**/
	@SuppressWarnings("checkstyle:Dynamic")
	public function getChildIDArray():Array<Dynamic>
	{
		return null;
	}

	/**
		Returns whether a text at the given place is the label of the component.
	**/
	public function isLabeledBy(labelBounds:Rectangle):Bool
	{
		return false;
	}
}
#else
typedef AccessibilityImplementation = flash.accessibility.AccessibilityImplementation;
#end
