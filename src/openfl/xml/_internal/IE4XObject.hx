package openfl.xml._internal;

#if !flash
/**
	The property access of an XML or XMLList value, declared once for both.

	`openfl.Lib.delete()` calls it, and so does compiled ActionScript 3.0 code
	that reads, writes, deletes or tests a property of a value whose type it
	does not know: the value is an XML or XMLList value when it is an
	`IE4XObject`. Lib refers to this interface so that the XML classes are
	only compiled into a project that uses them, and so it names neither
	class: a list given or returned here is an `E4XList`, a node an
	`E4XNode`.

	A property name is a String (`"a"`, `"@a"` for an attribute, `"*"`,
	`"@*"`, or an index such as `"0"`), a number, which is an index when it is
	a whole number from 0, or a QName, which is matched strictly: its
	namespace only, or every namespace when its URI is null.
**/
@:keep
@:noCompletion
interface IE4XObject
{
	/**
		The `delete` operator: section 11.4.1. `name` is a property name, or
		the index of an item for a list. With `attribute`, a QName or a String
		is the name of an attribute, so that `delete x.@ns::a` can be done.
	**/
	public function deleteProperty(name:Dynamic, attribute:Bool = false):Bool;

	/**
		The filtering predicate operator, `x.(predicate)`: section 11.2.4. A
		new list of the items, in order, for which `predicate`, a function
		given each item and returning a Bool, returns true; an XML value is
		filtered as a list of itself. The new list has no
		target, so assigning to a name of it when it is empty creates nothing.

		Serves compiled ActionScript 3.0 code, which looks up a name of the
		predicate on the item first, with `hasProperty()` and `getProperty()`.
	**/
	public function filter(predicate:Dynamic->Bool):Dynamic;

	/**
		[[Descendants]] with a name matched as the E4X syntax matches it, for
		`x..a`, `x..@a` and `x..ns::a`. The `descendants()` method matches a
		QName more loosely, as it does in Flash Player.

		Serves compiled ActionScript 3.0 code.
	**/
	public function getDescendants(name:Dynamic, attribute:Bool = false):Dynamic;

	/**
		[[Get]]: the value of `x.a`, `x.@a`, `x[e]`, `x.*`, `x.@*`, `x.ns::a`,
		`x.@ns::a` and `list[i]`. A name gives an XMLList. An index gives an
		XML or null: index 0 of an XML is the XML itself.

		Serves compiled ActionScript 3.0 code.
	**/
	public function getProperty(name:Dynamic, attribute:Bool = false):Dynamic;

	/**
		The `in` operator, `name in x`, as Flash Player applies it:
		[[HasProperty]] for the name's string (an index, a child element, or
		with `@` an attribute), or one of the names that XML's prototype has,
		such as `"toString"`. A QName is taken as its string, `"uri::name"`,
		as Flash Player takes it. A filter's predicate looks a name up on the
		item with this first.

		Serves compiled ActionScript 3.0 code.
	**/
	public function hasProperty(name:Dynamic):Bool;

	/**
		[[Put]]: every assignment to a property, as `x.a = v`, `x.@a = v`,
		`x.ns::a = v` and `list[i] = v`.

		Serves compiled ActionScript 3.0 code.

		@throws TypeError An index of an XML (#1087), or a name of a list of
		more than one item (#1089).
	**/
	public function setProperty(name:Dynamic, value:Dynamic, attribute:Bool = false):Void;
}
#end
