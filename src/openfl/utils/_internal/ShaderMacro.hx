package openfl.utils._internal;

#if macro
import haxe.macro.Compiler;
import haxe.macro.Context;
import haxe.macro.Expr;
import haxe.macro.Type;

using haxe.macro.ExprTools;
using haxe.macro.Tools;
using haxe.macro.TypeTools;

@SuppressWarnings("checkstyle:FieldDocComment")
class ShaderMacro
{
	#if 0
	private static var __suppressWarning:Array<Class<Dynamic>> = [Expr];
	#end

	public static function build():Array<Field>
	{
		#if (haxe >= "4.3.0")
		function makeMetadata(type:Int, frag:Bool)
		{
			var t = switch (type)
			{
				case 1: "Body";
				case 2: "Header";
				default: "Source";
			}

			var fr = (frag) ? "Fragment" : "Vertex";

			var params = "Sets the " + fr.toLowerCase() + " " + t.toLowerCase() + ((t == "Source") ? "" : "pragma ") + "code of the `Shader` class.\n\n";

			if (type == 0)
			{
				params = "`Warning`: this will override the source code of the extended class. to append the logic with the previous `Shader` classes, use `@:gl" 
				+ fr + "Header` or `@:gl" + fr + "Body instead.";
			}
			else
			{
				params = "`Warning`: this will append all the previous classes that have called @:gl" + fr + t + ". to override the logic of the previous `Shader` classes, use  `@:gl" 
				+ fr + "Source` instead.";
			}

			params += "\n\n if you want to use the `Header` or `Body` code block inside your source, you will need to instance `#pragma header` or `#pragma body` respectively to inject the code inside the source code";


			Compiler.registerCustomMetadata(
			{
				metadata: ':gl$fr$t',
				doc: 'Sets the ${fr.toLowerCase()} ${(t == "Source") ? "shader" :  t.toLowerCase() + " pragma code"} of the class',
				targets: [Expr],
				platforms: [Cross],
				params: [t.toLowerCase() + " code: The code block as a `String`"]
			});
		}

		makeMetadata(0, true);
		makeMetadata(1, true);
		makeMetadata(2, true);


		makeMetadata(0, false);
		makeMetadata(1, false);
		makeMetadata(2, false);
		#end
		
		var fields = Context.getBuildFields();

		var glFragmentHeader = "";
		var glFragmentBody = "";
		var glVertexHeader = "";
		var glVertexBody = "";

		var glFragmentSource:String = null;
		var glVertexSource:String = null;

		for (field in fields)
		{
			for (meta in field.meta)
			{
				switch (meta.name)
				{
					case "glFragmentSource", ":glFragmentSource":
						glFragmentSource = meta.params[0].getValue();

					case "glVertexSource", ":glVertexSource":
						glVertexSource = meta.params[0].getValue();

					case "glFragmentHeader", ":glFragmentHeader":
						glFragmentHeader = meta.params[0].getValue();

					case "glFragmentBody", ":glFragmentBody":
						glFragmentBody = meta.params[0].getValue();

					case "glVertexHeader", ":glVertexHeader":
						glVertexHeader = meta.params[0].getValue();

					case "glVertexBody", ":glVertexBody":
						glVertexBody = meta.params[0].getValue();

					default:
				}
			}
		}

		var pos = Context.currentPos();
		var localClass = Context.getLocalClass().get();
		var superClass = localClass.superClass != null ? localClass.superClass.t.get() : null;
		var parent = superClass;
		var parentFields:Array<ClassField>;

		while (parent != null)
		{
			parentFields = [parent.constructor.get()].concat(parent.fields.get());

			for (field in parentFields)
			{
				for (meta in field.meta.get())
				{
					switch (meta.name)
					{
						case "glFragmentSource", ":glFragmentSource":
							if (glFragmentSource == null) glFragmentSource = meta.params[0].getValue();

						case "glVertexSource", ":glVertexSource":
							if (glVertexSource == null) glVertexSource = meta.params[0].getValue();

						case "glFragmentHeader", ":glFragmentHeader":
							glFragmentHeader = meta.params[0].getValue() + "\n" + glFragmentHeader;

						case "glFragmentBody", ":glFragmentBody":
							glFragmentBody = meta.params[0].getValue() + "\n" + glFragmentBody;

						case "glVertexHeader", ":glVertexHeader":
							glVertexHeader = meta.params[0].getValue() + "\n" + glVertexHeader;

						case "glVertexBody", ":glVertexBody":
							glVertexBody = meta.params[0].getValue() + "\n" + glVertexBody;

						default:
					}
				}
			}

			parent = parent.superClass != null ? parent.superClass.t.get() : null;
		}

		if (glVertexSource != null || glFragmentSource != null)
		{
			if (glFragmentSource != null && glFragmentHeader != null && glFragmentBody != null)
			{
				glFragmentSource = StringTools.replace(glFragmentSource, "#pragma header", glFragmentHeader);
				glFragmentSource = StringTools.replace(glFragmentSource, "#pragma body", glFragmentBody);
			}

			if (glVertexSource != null && glVertexHeader != null && glVertexBody != null)
			{
				glVertexSource = StringTools.replace(glVertexSource, "#pragma header", glVertexHeader);
				glVertexSource = StringTools.replace(glVertexSource, "#pragma body", glVertexBody);
			}

			var shaderDataFields:Array<Field> = [];
			var uniqueFields:Array<Field> = [];

			processFields(glVertexSource, "attribute", shaderDataFields, pos);
			processFields(glVertexSource, "uniform", shaderDataFields, pos);
			processFields(glFragmentSource, "uniform", shaderDataFields, pos);

			if (shaderDataFields.length > 0)
			{
				var fieldNames = new Map<String, Bool>();

				for (field in shaderDataFields)
				{
					parent = superClass;

					while (parent != null)
					{
						for (parentField in parent.fields.get())
						{
							if (parentField.name == field.name)
							{
								fieldNames.set(field.name, true);
							}
						}

						parent = parent.superClass != null ? parent.superClass.t.get() : null;
					}

					if (!fieldNames.exists(field.name))
					{
						uniqueFields.push(field);
					}

					fieldNames[field.name] = true;
				}
			}

			for (field in fields)
			{
				switch (field.name)
				{
					case "new":
						var block = switch (field.kind)
						{
							case FFun(f):
								if (f.expr == null) null;

								switch (f.expr.expr)
								{
									case EBlock(e): e;
									default: null;
								}

							default: null;
						}

						if (glVertexSource != null)
						{
							block.unshift(macro if (__glVertexSource == null)
							{
								__glVertexSource = $v{glVertexSource};
							});
						}

						if (glFragmentSource != null)
						{
							block.unshift(macro if (__glFragmentSource == null)
							{
								__glFragmentSource = $v{glFragmentSource};
							});
						}

						block.push(Context.parse("__isGenerated = true", pos));
						block.push(Context.parse("__initGL ()", pos));

					default:
				}
			}

			fields = fields.concat(uniqueFields);
		}

		return fields;
	}

	private static function processFields(source:String, storageType:String, fields:Array<Field>, pos:Position):Void
	{
		if (source == null) return;

		source = stripComments(source);

		var lastMatch = 0, position, regex, field:Field, name, type;

		if (storageType == "uniform")
		{
			regex = ~/uniform ([A-Za-z0-9]+) ([A-Za-z0-9_]+)/;
		}
		else
		{
			regex = ~/attribute ([A-Za-z0-9]+) ([A-Za-z0-9_]+)/;
		}

		var fieldAccess:Access;

		while (regex.matchSub(source, lastMatch))
		{
			type = regex.matched(1);
			name = regex.matched(2);

			if (StringTools.startsWith(name, "gl_"))
			{
				continue;
			}

			if (StringTools.startsWith(name, "openfl_"))
			{
				fieldAccess = APrivate;
			}
			else
			{
				fieldAccess = APublic;
			}

			if (StringTools.startsWith(type, "sampler"))
			{
				field = {
					name: name,
					meta: [],
					access: [fieldAccess],
					kind: FVar(macro :openfl.display.ShaderInput<openfl.display.BitmapData>),
					pos: pos
				};
			}
			else
			{
				var parameterType:openfl.display.ShaderParameterType = switch (type)
				{
					case "bool": BOOL;
					case "double", "float": FLOAT;
					case "int", "uint": INT;
					case "bvec2": BOOL2;
					case "bvec3": BOOL3;
					case "bvec4": BOOL4;
					case "ivec2", "uvec2": INT2;
					case "ivec3", "uvec3": INT3;
					case "ivec4", "uvec4": INT4;
					case "vec2", "dvec2": FLOAT2;
					case "vec3", "dvec3": FLOAT3;
					case "vec4", "dvec4": FLOAT4;
					case "mat2", "mat2x2": MATRIX2X2;
					case "mat2x3": MATRIX2X3;
					case "mat2x4": MATRIX2X4;
					case "mat3x2": MATRIX3X2;
					case "mat3", "mat3x3": MATRIX3X3;
					case "mat3x4": MATRIX3X4;
					case "mat4x2": MATRIX4X2;
					case "mat4x3": MATRIX4X3;
					case "mat4", "mat4x4": MATRIX4X4;
					default: null;
				}

				switch (parameterType)
				{
					case BOOL, BOOL2, BOOL3, BOOL4:
						field = {
							name: name,
							meta: [{name: ":keep", pos: pos}],
							access: [fieldAccess],
							kind: FVar(macro :openfl.display.ShaderParameter<Bool>),
							pos: pos
						};

					case INT, INT2, INT3, INT4:
						field = {
							name: name,
							meta: [{name: ":keep", pos: pos}],
							access: [fieldAccess],
							kind: FVar(macro :openfl.display.ShaderParameter<Int>),
							pos: pos
						};

					default:
						field = {
							name: name,
							meta: [{name: ":keep", pos: pos}],
							access: [fieldAccess],
							kind: FVar(macro :openfl.display.ShaderParameter<Float>),
							pos: pos
						};
				}
			}

			if (StringTools.startsWith(name, "openfl_"))
			{
				field.meta = [
					{name: ":keep", pos: pos},
					{name: ":dox", params: [macro hide], pos: pos},
					{name: ":noCompletion", pos: pos},
					{name: ":allow", params: [macro openfl.display._internal], pos: pos}
				];
			}
			else
			{
				field.meta = [{name: ":keep", pos: pos}];
			}

			fields.push(field);

			position = regex.matchedPos();
			lastMatch = position.pos + position.len;
		}
	}

	private static function stripComments(source:String):String
	{
		// Like the GLSL preprocessor, replace each comment with a space, so that words like
		// "uniform" or "attribute" inside a comment are not parsed as declarations
		return ~/\/\*[\s\S]*?\*\/|\/\/[^\n]*/g.replace(source, " ");
	}
}
#end
