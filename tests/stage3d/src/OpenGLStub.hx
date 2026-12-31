package;

#if macro
import haxe.macro.Context;
import haxe.macro.Expr;
import haxe.macro.Type;
import haxe.macro.TypeTools;

class OpenGLStub
{
	// A method for each one of Lime's, which notes the call and doesn't pass it on
	public static function build():Array<Field>
	{
		var fields = Context.getBuildFields();
		var own = [for (field in fields) field.name => true];
		for (field in Context.getLocalClass().get().superClass.t.get().fields.get())
		{
			if (!field.isPublic || own.exists(field.name)) continue;
			switch ([field.kind, Context.follow(field.type)])
			{
				case [FMethod(MethNormal), TFun(args, ret)]:
					var name = field.name;
					var values = [for (arg in args) macro $i{arg.name}];
					var note = macro note($v{name}, ($a{values} : Array<Dynamic>));
					var result = StringTools.startsWith(name, "create") ? macro cast createObject() : getDefault(ret);
					fields.push({
						name: name,
						access: [APublic, AOverride],
						pos: Context.currentPos(),
						kind: FFun({
							args: [
								for (arg in args)
									{name: arg.name, type: TypeTools.toComplexType(arg.t), opt: arg.opt}
							],
							ret: TypeTools.toComplexType(ret),
							expr: result == null ? note : macro
								{
									$note;
									return $result;
								}
						})
					});
				default:
			}
		}
		return fields;
	}

	private static function getDefault(type:Type):Expr
	{
		return switch (TypeTools.toString(Context.follow(type)))
		{
			case "Void": null;
			case "Int": macro 0;
			case "Float": macro 0.0;
			case "Bool": macro false;
			case "String": macro "";
			// null is no value for these where types are static
			case "lime.utils.DataPointer": macro 0;
			case "haxe.Int64": macro haxe.Int64.ofInt(0);
			case type if (StringTools.startsWith(type, "Array")): macro [];
			default: macro null;
		}
	}
}
#elseif lime_cffi
import lime._internal.backend.native.NativeOpenGLRenderContext;
import lime.graphics.opengl.GL.GLObject;
import lime.graphics.opengl.GLProgram;
import lime.graphics.opengl.GLShader;
import lime.utils.Bytes;

/**
	Lime's OpenGL without a driver behind it, for tests of which calls are made. It needs no window.
**/
@:build(OpenGLStub.build())
@:access(lime._internal.backend.native.NativeOpenGLRenderContext)
@:access(lime.graphics.opengl.GLObject)
class OpenGLStub extends NativeOpenGLRenderContext
{
	public var calls:Array<String> = [];

	// The 4 bytes of each pixel that a texture got last
	public var lastPixels:haxe.io.Bytes;

	private var lastID:Int = 0;

	public function new()
	{
		super();
		calls = [];
	}

	// The calls of a method noted so far, like "scissor(0, 0, 10, 10)"
	public function named(name:String):Array<String>
	{
		return [for (call in calls) if (StringTools.startsWith(call, name + "(")) call];
	}

	private function note(name:String, values:Array<Dynamic>):Void
	{
		if (name == "texImage2D")
		{
			// Lime gives the address alone, so this is what OpenGL would read
			var width:Int = values[3];
			var height:Int = values[4];
			lastPixels = values[8] == 0 ? null : Bytes.__fromNativePointer(values[8], width * height * 4);
		}
		if (calls != null) calls.push(name + "(" + [for (value in values) describe(value)].join(", ") + ")");
	}

	private function describe(value:Dynamic):String
	{
		switch (Type.typeof(value))
		{
			case TNull, TBool, TInt, TFloat:
				return Std.string(value);
			default:
				if ((value is String)) return value;
				if ((value is GLObject)) return "#" + (cast value : GLObject).id;
				return "?";
		}
	}

	private function createObject():GLObject
	{
		return new GLObject(++lastID);
	}

	public override function checkFramebufferStatus(target:Int):Int
	{
		return FRAMEBUFFER_COMPLETE;
	}

	public override function getParameter(pname:Int):Dynamic
	{
		if (pname == VERSION) return "2.1";
		if (pname == VENDOR || pname == RENDERER || pname == SHADING_LANGUAGE_VERSION) return "";
		return 1024;
	}

	// Each program is linked, and none has a uniform
	public override function getProgramParameter(program:GLProgram, pname:Int):Dynamic
	{
		return pname == LINK_STATUS ? 1 : 0;
	}

	public override function getShaderParameter(shader:GLShader, pname:Int):Dynamic
	{
		return 1;
	}
}
#end
