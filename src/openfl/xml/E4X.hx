package openfl.xml;

import haxe.macro.Expr;
#if macro
import haxe.macro.Context;

using haxe.macro.ExprTools;
#end

/**
	The E4X `delete` operator of ActionScript 3.0, which Haxe does not have.

	Call `delete()` with the property you would have written after `delete`
	in ActionScript 3.0. It removes the property from the XML object it
	belongs to, on every target.

	```haxe
	import openfl.xml.E4X.delete;

	delete(xml.item);          // every child element named item
	delete(xml.order.item);    // the same, in every order element
	delete(xml["@id"]);        // the id attribute
	delete(xml["*"]);          // every child
	delete(xml.item[0]);       // the first item element
	delete(xml[qname]);        // the children that a QName object names
	```

	A name that is also a method of the XML class, such as `name` or `text`,
	names the child elements here, as it does after `delete` in ActionScript
	3.0.

	A class that has `@:build(openfl.xml.E4X.build())` can write `@delete`
	in front of the property instead:

	```haxe
	@:build(openfl.xml.E4X.build())
	class Main
	{
		public function removeItems(xml:XML):Void
		{
			@delete xml.item;
		}
	}
	```

	Without that line on the class, Haxe ignores `@delete` and nothing is
	removed, and the compiler does not report it. `delete()` does not need
	the line.
**/
class E4X
{
	/**
		Removes a property of an XML or XMLList object, as the `delete`
		operator of ActionScript 3.0 does.

		@param property The property to remove: `object.name`, or
		`object[name]`, where the name is a String, an index of an XMLList
		object, or a QName object. A String that starts with `@` names an
		attribute, and `"*"` and `"@*"` name every child and every attribute.
		@return `true`. For an object that is not XML, whether the field was
		there to remove.
	**/
	public static macro function delete(property:Expr):Expr
	{
		var object:Expr;
		var name:Expr;
		switch (property.expr)
		{
			case EField(target, field):
				object = target;
				name = macro $v{field};
			case EArray(target, index):
				object = target;
				name = index;
			case EParenthesis(inner):
				return macro @:pos(property.pos) openfl.xml.E4X.delete($inner);
			default:
				return Context.error("delete() takes a property, written as object.name or object[name]", property.pos);
		}

		if (Context.defined("flash"))
		{
			return macro @:pos(property.pos) (untyped __delete__($object, $name) : Bool);
		}
		return macro @:pos(property.pos) openfl.xml._internal.E4XNode.deleteProperty($object, $name);
	}

	/**
		Makes `@delete property` stand for `delete(property)` in the methods
		of a class. Use it as `@:build(openfl.xml.E4X.build())`.
	**/
	public static macro function build():Array<Field>
	{
		var fields = Context.getBuildFields();
		for (field in fields)
		{
			switch (field.kind)
			{
				case FFun(f):
					if (f.expr != null) f.expr = __rewrite(f.expr);
				case FVar(type, expr):
					if (expr != null) field.kind = FVar(type, __rewrite(expr));
				case FProp(get, set, type, expr):
					if (expr != null) field.kind = FProp(get, set, type, __rewrite(expr));
			}
		}
		return fields;
	}

	#if macro
	private static function __rewrite(expr:Expr):Expr
	{
		return switch (expr.expr)
		{
			case EMeta(entry, inner):
				if (entry.name == "delete")
				{
					macro @:pos(expr.pos) openfl.xml.E4X.delete($inner);
				}
				else
				{
					expr.map(__rewrite);
				}
			default:
				expr.map(__rewrite);
		}
	}
	#end
}
