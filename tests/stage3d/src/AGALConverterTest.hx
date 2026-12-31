package;

#if !flash
import openfl.display._internal.SamplerState;
import openfl.display3D._internal.AGALConverter;
import openfl.errors.Error;
import openfl.utils.AGALMiniAssembler;
import openfl.utils.ByteArray;
#end
import utest.Assert;
import utest.Test;

class AGALConverterTest extends Test
{
	#if !flash
	private var limitedProfile:Null<Bool>;

	public function setup()
	{
		// unit tests have no GL context to ask for the profile
		limitedProfile = @:privateAccess AGALConverter.limitedProfile;
		@:privateAccess AGALConverter.limitedProfile = true;
	}

	public function teardown()
	{
		@:privateAccess AGALConverter.limitedProfile = limitedProfile;
	}
	#end

	#if flash
	@Ignored
	#end
	public function test_convertToGLSL_texture()
	{
		#if !flash
		var glsl = convertFragment("tex ft0, v0, fs0 <2d, linear, nomip>\nmov oc, ft0", true);

		Assert.isTrue(glsl.indexOf("uniform sampler2D sampler0;") > -1);
		Assert.equals(-1, glsl.indexOf("_alpha"));
		#end
	}

	#if flash
	@Ignored
	#end
	public function test_convertToGLSL_compressedTextureWithAlpha()
	{
		#if !flash
		var source = "tex ft0, v0, fs0 <2d, linear, nomip, dxt5>\nmov oc, ft0";

		// with separate alpha textures (ETC1), the alpha channel comes from an extra sampler
		var glsl = convertFragment(source, true);

		Assert.isTrue(glsl.indexOf("uniform sampler2D sampler0;") > -1);
		Assert.isTrue(glsl.indexOf("uniform sampler2D sampler0_alpha;") > -1);
		Assert.isTrue(glsl.indexOf("uniform bool sampler0_alphaEnabled;") > -1);

		// without them, the texture is sampled like any other one, without extra samplers
		glsl = convertFragment(source, false);

		Assert.isTrue(glsl.indexOf("uniform sampler2D sampler0;") > -1);
		Assert.equals(-1, glsl.indexOf("_alpha"));
		#end
	}

	#if flash
	@Ignored
	#end
	public function test_convertToGLSL_samplerState()
	{
		#if !flash
		var samplerStates = new Array<SamplerState>();
		convertFragment("tex ft0, v0, fs1 <2d, linear, nomip, dxt5>\nmov oc, ft0", false, samplerStates);

		Assert.isNull(samplerStates[0]);
		Assert.isTrue(samplerStates[1].textureAlpha);
		#end
	}

	#if flash
	@Ignored
	#end
	public function test_convertToGLSL_matrixFromVaryings()
	{
		#if !flash
		// a varying is a vec4 written by the vertex shader: declared as a matrix, the program would not link
		for (op in ["m33", "m34", "m44"])
		{
			var destination = (op == "m44" ? "ft0" : "ft0.xyz");
			var glsl = convertFragment("mov ft0, v0\n" + op + " " + destination + ", ft0, v2\nmov oc, ft0", false);

			Assert.equals(-1, glsl.indexOf("mat"), op);
			Assert.isTrue(glsl.indexOf("varying vec4 v2;") > -1, op);
			Assert.isTrue(glsl.indexOf("dot(") > -1, op);
		}

		// a constant can still be one
		var glsl = convertFragment("m44 ft0, v0, fc0\nmov oc, ft0", false);

		Assert.isTrue(glsl.indexOf("mat4") > -1);
		#end
	}

	#if !flash
	// The first line of the program for each of its instructions, without the comment
	private function getLines(glsl:String):Array<String>
	{
		return [
			for (line in glsl.split("\n")) if (line.indexOf("; // ") > -1) StringTools.trim(line.substring(0, line.indexOf("; // ")))
		];
	}

	private function getUniforms(glsl:String):Array<String>
	{
		return [
			for (line in glsl.split("\n")) if (line.indexOf("uniform ") == 0 && line.indexOf("PositionScale") == -1) line.substring(8, line.length - 1)
		];
	}
	#end

	#if flash
	@Ignored
	#end
	public function test_convertToGLSL_matrixWithWriteMask()
	{
		#if !flash
		// the product is a vec4, whatever is written of it. AIR 32 takes each mask for m44, and .xyz alone for the others
		var glsl = convertVertex("m34 vt0.xyz, va0, vc0\nm44 vt0.x, va0, vc0\nm44 vt0, va0.xyzz, vc0\nm44 op, va0, vc0");
		Assert.same([
			"vt0.xyz = (va0 * vc0).xyz",
			"vt0.x = (va0 * vc0).x",
			"vt0 = va0.xyzz * vc0",
			"gl_Position = va0 * vc0"
		], getLines(glsl).slice(0, 4));

		glsl = convertVertex("m44 vt0.yz, va0, vc[va1.x+4]\nmov op, vt0");
		Assert.isTrue(getLines(glsl)[0].indexOf("vt0.yz = vec4(dot(") == 0);
		Assert.isTrue(StringTools.endsWith(getLines(glsl)[0], ").yz"));
		#end
	}

	#if flash
	@Ignored
	#end
	public function test_convertToGLSL_constantAsMatrixAndVector()
	{
		#if !flash
		var product = "vec4(dot(va0,vc0), dot(va0,vc1), dot(va0,vc2), dot(va0,vc3))";
		var vectors = ["vec4 vc0", "vec4 vc1", "vec4 vc2", "vec4 vc3"];

		var glsl = convertVertex("m44 op, va0, vc0\nmov v0, vc0");
		Assert.same(vectors, getUniforms(glsl));
		Assert.equals("gl_Position = " + product, getLines(glsl)[0]);

		glsl = convertVertex("mov v0, vc0\nm44 op, va0, vc0");
		Assert.same(vectors, getUniforms(glsl));
		Assert.equals("gl_Position = " + product, getLines(glsl)[1]);

		// the names of the others are not that of the matrix
		Assert.same(["mat4 vc0", "vec4 vc1"], getUniforms(convertVertex("m44 op, va0, vc0\nmov v0, vc1")));
		Assert.same(["mat4 vc0", "vec4 vc4"], getUniforms(convertVertex("m44 op, va0, vc0\nmov v0, vc4")));

		// a matrix that shares a row with one that is made of vectors
		Assert.same(["vec4 vc0", "vec4 vc1", "vec4 vc2", "vec4 vc3", "vec4 vc4", "vec4 vc5", "vec4 vc6"],
			getUniforms(convertVertex("m44 vt0, va0, vc3\nm44 op, vt0, vc0\nmov v0, vc0")));

		for (op in ["m33", "m34"])
		{
			glsl = convertVertex(op + " vt0.xyz, va0, vc0\nmov vt0.w, vc0.w\nmov op, vt0");
			Assert.same(["vec4 vc0", "vec4 vc1", "vec4 vc2"], getUniforms(glsl), op);
		}
		#end
	}

	#if flash
	@Ignored
	#end
	public function test_convertToGLSL_constantAsArrayAndVector()
	{
		#if !flash
		for (source in ["mov vt0, vc[va0.x+4]\nadd op, vt0, vc4.xxyy", "mov vt0, vc4.xxyy\nadd op, vt0, vc[va0.x+4]"])
		{
			var glsl = convertVertex(source);
			Assert.same(["vec4 vc4[128]"], getUniforms(glsl));
			Assert.isTrue(glsl.indexOf("vc4[0].xxyy") > -1);
			Assert.isTrue(glsl.indexOf("vc4[ int(va0.x) +0]") > -1);
		}

		var glsl = convertVertex("m44 vt0, va0, vc4\nadd op, vt0, vc[va1.x+4]");
		Assert.same(["vec4 vc4[128]", "vec4 vc5", "vec4 vc6", "vec4 vc7"], getUniforms(glsl));
		Assert.equals("vt0 = vec4(dot(va0,vc4[0]), dot(va0,vc5), dot(va0,vc6), dot(va0,vc7))", getLines(glsl)[0]);
		#end
	}

	#if flash
	@Ignored
	#end
	public function test_convertToGLSL_constantAsIndexAndMatrix()
	{
		#if !flash
		for (source in ["mov vt0, vc[vc0.x+4]\nm44 op, va0, vc0\nmov v0, vt0", "m44 op, va0, vc0\nmov vt0, vc[vc0.x+4]\nmov v0, vt0"])
		{
			var glsl = convertVertex(source);
			var uniforms = getUniforms(glsl);
			uniforms.sort(Reflect.compare);
			Assert.same(["vec4 vc0", "vec4 vc1", "vec4 vc2", "vec4 vc3", "vec4 vc4[128]"], uniforms);
			Assert.isTrue(getLines(glsl).indexOf("gl_Position = vec4(dot(va0,vc0), dot(va0,vc1), dot(va0,vc2), dot(va0,vc3))") > -1);
			Assert.isTrue(getLines(glsl).indexOf("vt0 = vc4[ int(vc0.x) +0]") > -1);
		}

		// one that is the index alone has nothing to do with the matrix
		var uniforms = getUniforms(convertVertex("mov vt0, vc[vc9.x+4]\nm44 op, va0, vc0\nmov v0, vt0"));
		uniforms.sort(Reflect.compare);
		Assert.same(["mat4 vc0", "vec4 vc4[128]", "vec4 vc9"], uniforms);
		#end
	}

	#if flash
	@Ignored
	#end
	public function test_convertToGLSL_wrap()
	{
		#if !flash
		for (wrap in ["clamp", "repeat", "clamp_u_repeat_v", "repeat_u_clamp_v"])
		{
			var samplerStates = new Array<SamplerState>();
			convertFragment("tex oc, v0, fs0 <2d, linear, " + wrap + ">", false, samplerStates);
			Assert.equals(wrap, (samplerStates[0].wrap : String));
		}
		#end
	}

	#if flash
	@Ignored
	#end
	public function test_convertToGLSL_instanceID()
	{
		#if !flash
		var glsl = convertVertex("mul vt0, iid.x, vc0\nadd vt0, vt0, vc[iid.x+4]\nadd op, va0, vt0\nmov v0, iid.xyzw");

		Assert.equals(2, glsl.split("attribute ").length - 1);
		Assert.isTrue(glsl.indexOf("attribute float iid;\n") > -1);
		Assert.isTrue(glsl.indexOf("\tvec4 iid0 = vec4(iid);\n") > glsl.indexOf("void main() {"));
		Assert.isTrue(glsl.indexOf("vt0 = iid0.xxxx * vc0;") > -1);
		Assert.isTrue(glsl.indexOf("vc4[ int(iid0.x) +0]") > -1);
		Assert.isTrue(glsl.indexOf("v0 = iid0;") > -1);

		// other programs have nothing of it
		Assert.equals(-1, convertVertex("mov op, va0\nmov v0, va0").indexOf("iid"));
		#end
	}

	#if flash
	@Ignored
	#end
	public function test_convertToGLSL_instanceID_errors()
	{
		#if !flash
		// the assembler refuses these, so the register is written into the byte code
		var agal = new AGALMiniAssembler().assemble("fragment", "mov ft0, v0\nmov oc, ft0");
		agal[7 + 24 + 8 + 4] = 7;
		Assert.equals("Error #3788: Instance id register can only be read in the vertex shader.", errorOf(agal));

		agal = new AGALMiniAssembler().assemble("vertex", "mov op, va0\nmov vt0, va0");
		agal[7 + 24 + 4 + 3] = 7;
		Assert.equals("Error #3786: AGAL validation failed: Instance id register can not be written to for destination operand at token 2 of vertex program.",
			errorOf(agal));

		agal = new AGALMiniAssembler().assemble("fragment", "mov ft0, v0\nmov oc, ft0");
		agal[7 + 4 + 3] = 7;
		Assert.equals("Error #3786: AGAL validation failed: Instance id register can not be written to for destination operand at token 1 of fragment program.",
			errorOf(agal));
		#end
	}

	#if flash
	@Ignored
	#end
	public function test_convertToGLSL_constantArray()
	{
		#if !flash
		function arrays(source:String, version:Int, maxConstants:Int):String
		{
			var glsl = AGALConverter.convertToGLSL(new AGALMiniAssembler().assemble("vertex", source, version), null, true, maxConstants);
			return [for (line in glsl.split("\n")) if (line.indexOf("uniform vec4 vc") == 0 && line.indexOf("[") > -1) line.substring(13, line.length - 1)].join(" ");
		}

		var one = "mov op, vc[va0.x+4]";
		Assert.equals("vc4[128]", arrays(one, 1, 1024));
		Assert.equals("vc4[246]", arrays(one, 2, 1024));
		Assert.equals("vc4[246]", arrays(one, 3, 1024));
		Assert.equals("vc127[123]", arrays("mov op, vc[va0.x+127]", 3, 1024));
		// Beside it is vcPositionScale
		Assert.equals("vc4[246]", arrays(one, 3, 247));
		Assert.equals("vc4[246]", arrays(one, 3, 249));
		Assert.equals("vc4[245]", arrays(one, 3, 246));
		Assert.equals("vc4[129]", arrays(one, 3, 130));
		// The size that it always had, also where the number is not known
		Assert.equals("vc4[128]", arrays(one, 3, 129));
		Assert.equals("vc4[128]", arrays(one, 3, 64));
		Assert.equals("vc4[128]", arrays(one, 3, 0));

		// The room is shared, and the other constants come first
		Assert.equals("vc4[149] vc5[149]", arrays("mov vt0, vc[va0.x+4]\nadd op, vt0, vc[va0.x+5]", 3, 300));
		Assert.equals("vc4[198]", arrays("mov vt0, vc[va0.x+4]\nadd op, vt0, vc0", 3, 200));
		Assert.equals("vc4[195]", arrays("m44 vt0, va1, vc0\nadd op, vt0, vc[va0.x+4]", 3, 200));
		#end
		Assert.pass();
	}

	#if !flash
	private function convertVertex(source:String):String
	{
		return AGALConverter.convertToGLSL(new AGALMiniAssembler().assemble("vertex", source, 3), null);
	}

	private function errorOf(agal:ByteArray):String
	{
		try
		{
			AGALConverter.convertToGLSL(agal, null);
		}
		catch (e:Error)
		{
			Assert.equals("Error #" + e.errorID + ":", e.message.substr(0, 12));
			return e.message;
		}
		return null;
	}

	private function convertFragment(source:String, separateAlphaTextures:Bool, samplerStates:Array<SamplerState> = null):String
	{
		var agal = new AGALMiniAssembler().assemble("fragment", source);
		return AGALConverter.convertToGLSL(agal, samplerStates, separateAlphaTextures);
	}
	#end
}
