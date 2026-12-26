package;

#if macro
import haxe.macro.Context;
import haxe.macro.Expr;
import haxe.macro.TypeTools;

class OpenGLCalls
{
	// A method for each one of Lime's that has no optional arguments, which looks for an error before and after it
	public static function build():Array<Field>
	{
		var fields = Context.getBuildFields();
		for (field in Context.getLocalClass().get().superClass.t.get().fields.get())
		{
			if (!field.isPublic || field.name == "getError" || field.name == "getParameter") continue;
			switch ([field.kind, Context.follow(field.type)])
			{
				case [FMethod(MethNormal), TFun(args, ret)]:
					var hasOptional = false;
					for (arg in args)
					{
						if (arg.opt) hasOptional = true;
					}
					if (hasOptional) continue;

					var name = field.name;
					var values = [for (arg in args) macro $i{arg.name}];
					var call = macro super.$name($a{values});
					var isVoid = TypeTools.toString(ret) == "Void";
					fields.push({
						name: name,
						access: [APublic, AOverride],
						pos: Context.currentPos(),
						kind: FFun({
							args: [for (arg in args) {name: arg.name, type: TypeTools.toComplexType(arg.t)}],
							ret: TypeTools.toComplexType(ret),
							expr: isVoid ? macro
								{
									beginCall($v{name}, ($a{values} : Array<Dynamic>));
									$call;
									endCall();
								} : macro
								{
									beginCall($v{name}, ($a{values} : Array<Dynamic>));
									var result = $call;
									endCall();
									return result;
								}
						})
					});
				default:
			}
		}
		return fields;
	}
}
#elseif lime_cffi
import lime._internal.backend.native.NativeOpenGLRenderContext;
import lime.graphics.opengl.GLProgram;

/**
	Lime's OpenGL, which looks for an error before and after each call, and names the call that gives one: macOS reports
	errors that no other system does.
**/
@:build(OpenGLCalls.build())
@:access(lime._internal.backend.native.NativeOpenGLRenderContext)
class OpenGLCalls extends NativeOpenGLRenderContext
{
	public var errors(default, null):Array<String>;

	private var calls:Array<String>;
	private var depth:Int = 0;
	private var textureUnit:Int = 0;

	public function new()
	{
		super();
		errors = [];
		calls = [];
	}

	private function beginCall(name:String, values:Array<Dynamic>):Void
	{
		// Some of the calls make others
		if (depth++ > 0 || calls == null) return;
		check("before " + name);
		if (name == "activeTexture") textureUnit = (values[0] : Int) - TEXTURE0;
		// The switch of the fixed pipeline, which macOS has for the first units only. It is the only one to report that
		if (name == "enable" && values[0] == TEXTURE_2D && textureUnit > 1) errors.push("TEXTURE_2D is enabled for unit " + textureUnit);
		calls.push(name + "(" + [for (value in values) describe(value)].join(", ") + ")");
	}

	private function endCall():Void
	{
		if (--depth > 0 || calls == null) return;
		check("by " + calls[calls.length - 1]);
	}

	private function check(where:String):Void
	{
		// what is asked here is not a call of OpenFL
		depth++;
		find(where);
		depth--;
	}

	private function find(where:String):Void
	{
		var error = getError();
		if (error == 0 || errors.length == 3) return;
		errors.push("error " + error + " " + where + ", call " + calls.length + " of " + calls.join("; ") + "; " + state());
	}

	private function describe(value:Dynamic):String
	{
		switch (Type.typeof(value))
		{
			case TNull, TBool, TInt, TFloat:
				return Std.string(value);
			default:
				var id = try Reflect.field(value, "id") catch (e:Dynamic) null;
				return id == null ? "?" : "#" + id;
		}
	}

	// What a call to draw depends on
	private function state():String
	{
		var values = [getParameter(VERSION), getParameter(RENDERER), "framebuffer " + checkFramebufferStatus(FRAMEBUFFER)];
		for (i in 0...8)
		{
			if (getVertexAttrib(i, VERTEX_ATTRIB_ARRAY_ENABLED) != 0) values.push("input " + i + " is on");
		}

		var program:GLProgram = getParameter(CURRENT_PROGRAM);
		if (program != null)
		{
			validateProgram(program);
			values.push("program " + describe(program) + " is valid: " + getProgramParameter(program, VALIDATE_STATUS) + " " + getProgramInfoLog(program));
			for (i in 0...(getProgramParameter(program, ACTIVE_ATTRIBUTES) : Int))
			{
				var name = getActiveAttrib(program, i).name;
				values.push(name + " at " + getAttribLocation(program, name));
			}
			for (i in 0...(getProgramParameter(program, ACTIVE_UNIFORMS) : Int))
			{
				var info = getActiveUniform(program, i);
				values.push(info.name + " type " + info.type + " at " + describe(getUniformLocation(program, info.name)));
			}
		}

		while (getError() != 0) {}
		return values.join(", ");
	}
}
#end
