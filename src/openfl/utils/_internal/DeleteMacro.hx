package openfl.utils._internal;

#if macro
import haxe.macro.Context;
import haxe.macro.Expr;

using haxe.macro.ExprTools;

@SuppressWarnings("checkstyle:FieldDocComment")
class DeleteMacro
{
	/**
		Makes `@delete object.name` stand for `Lib.delete(object, "name")` in
		the class it builds, and `@delete object[name]` for
		`Lib.delete(object, name)`.
	**/
	macro public static function build():Array<Field>
	{
		var fields = Context.getBuildFields();
		for (field in fields)
		{
			switch (field.kind)
			{
				case FFun(f):
					if (f.expr != null) f.expr = rewrite(f.expr);
				case FVar(type, expr):
					if (expr != null) field.kind = FVar(type, rewrite(expr));
				case FProp(get, set, type, expr):
					if (expr != null) field.kind = FProp(get, set, type, rewrite(expr));
			}
		}
		return fields;
	}

	private static function expand(property:Expr):Expr
	{
		return switch (property.expr)
		{
			case EField(object, field):
				macro @:pos(property.pos) openfl.Lib.delete($object, $v{field});
			case EArray(object, index):
				macro @:pos(property.pos) openfl.Lib.delete($object, $index);
			case EParenthesis(inner):
				expand(inner);
			default:
				Context.error("@delete takes a property, written as object.name or object[name]", property.pos);
		}
	}

	private static function rewrite(expr:Expr):Expr
	{
		return switch (expr.expr)
		{
			case EMeta(entry, inner):
				if (entry.name == "delete")
				{
					expand(inner);
				}
				else
				{
					expr.map(rewrite);
				}
			default:
				expr.map(rewrite);
		}
	}
}
#end
