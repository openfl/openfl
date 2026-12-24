package;

import utest.Assert;
import utest.Test;
#if !flash
import openfl.display.BitmapData;
import openfl.display3D.Context3D;
import openfl.display3D.IndexBuffer3D;
import openfl.display3D.Program3D;
import openfl.display3D.VertexBuffer3D;
import openfl.display3D.textures.RectangleTexture;
import openfl.display3D.textures.TextureBase;
import openfl.geom.Matrix3D;
import openfl.utils._internal.UInt8Array;
import openfl.utils.AGALMiniAssembler;
import openfl.Lib;
import openfl.Vector;
#end

/**
	Programs of `uploadSources()`, which Flash Player and AIR do not have: what is expected is what the
	documentation of `Program3D` says of the samplers. Without a Context3D nothing is drawn.
**/
#if !flash
@:access(openfl.display3D.Context3D)
@:access(openfl.display3D.Program3D)
#end
class Program3DSourcesTest extends Test
{
	#if !flash
	private static inline var VERTEX = "attribute vec2 position; void main(void) { gl_Position = vec4(position, 0.0, 1.0); }";

	private var context:Context3D;
	private var indices:IndexBuffer3D;
	private var target:RectangleTexture;
	private var textures:Array<TextureBase>;
	private var vertices:VertexBuffer3D;

	public function setup():Void
	{
		context = Lib.current.stage != null ? Lib.current.stage.context3D : null;
		if (context == null) return;

		vertices = context.createVertexBuffer(3, 2);
		vertices.uploadFromVector(new Vector([-1.0, -1, 3, -1, -1, 3]), 0, 3);
		indices = context.createIndexBuffer(3);
		indices.uploadFromVector(new Vector<UInt>([0, 1, 2]), 0, 3);
		target = context.createRectangleTexture(4, 4, BGRA, false);
		textures = [];
	}

	public function teardown():Void
	{
		if (context == null) return;

		for (i in 0...textures.length) context.setTextureAt(i, null);
		for (texture in textures) if (texture != null) texture.dispose();
		context.setVertexBufferAt(0, null);
		context.setProgram(null);
		context.setRenderToBackBuffer();
		target.dispose();
		vertices.dispose();
		indices.dispose();
	}

	public function test_numbers()
	{
		samplers("0 1 2", "uniform sampler2D u_tex0; uniform sampler2D u_tex1; uniform sampler2D u_tex2;", ["u_tex0", "u_tex1", "u_tex2"]);
		// whatever the name is
		samplers("0 1", "uniform sampler2D uImage0; uniform sampler2D uImage1;", ["uImage0", "uImage1"]);
	}

	public function test_onlyOne()
	{
		// It read the texture 0 whatever its name was before the others had textures of their own
		samplers("0", "uniform sampler2D uImage1;", ["uImage1"]);
		samplers("0", "uniform sampler2D diffuse;", ["diffuse"]);
		samplers("0", "uniform sampler2D tex15; uniform vec4 color2; // uniform sampler2D tex0;\n", ["tex15"]);
		// in both programs
		Assert.equals("tex3", Program3D.__getSamplerNames("uniform sampler2D tex3;", "uniform sampler2D tex3;").join(" "));
		// With another one, even one that is not used, the numbers count
		samplers("1", "uniform sampler2D uImage1; uniform sampler2D diffuse;", ["uImage1"]);
	}

	public function test_numbersInAnotherOrder()
	{
		samplers("0 1 2", "uniform sampler2D u_tex2; uniform sampler2D u_tex0; uniform sampler2D u_tex1;", ["u_tex0", "u_tex1", "u_tex2"]);
		samplers("3 1", "uniform sampler2D u_tex3; uniform sampler2D u_tex1;", ["u_tex3", "u_tex1"]);
	}

	public function test_withoutNumbers()
	{
		// In the order in which they are declared, not in that of their names or of their use
		samplers("2 0 1", "uniform sampler2D normal; uniform sampler2D shadow; uniform sampler2D diffuse;", ["diffuse", "normal", "shadow"]);
	}

	public function test_withAndWithoutNumbers()
	{
		samplers("1 0 3", "uniform sampler2D light; uniform sampler2D u_tex2; uniform sampler2D u_tex0; uniform sampler2D shade;",
			["light", "u_tex0", "shade"]);
		// The first of those with the same number has it
		samplers("1 0 2", "uniform sampler2D a1; uniform sampler2D b1; uniform sampler2D c;", ["a1", "b1", "c"]);
	}

	public function test_highNumbers()
	{
		// 15 is the last sampler, and what is no sampler's number is a part of the name like any other
		samplers("15 0", "uniform sampler2D tex15; uniform sampler2D tex16;", ["tex15", "tex16"]);
		samplers("0 1 2", "uniform sampler2D noise256; uniform sampler2D noise102; uniform sampler2D noise99999999999;",
			["noise256", "noise102", "noise99999999999"]);
		samplers("10 0", "uniform sampler2D bump2map; uniform sampler2D tex10;", ["tex10", "bump2map"]);
	}

	public function test_unused()
	{
		// The compiler drops a sampler that is not used, and the others have the textures that they would have with it
		samplers("0 2", "uniform sampler2D first; uniform sampler2D unused; uniform sampler2D last;", ["first", "last"]);
		samplers("1 2", "uniform sampler2D u_tex0; uniform sampler2D first; uniform sampler2D last;", ["first", "last"]);
	}

	public function test_declarations()
	{
		samplers("0 1 2", "uniform sampler2D first, second ,\n\tthird;", ["first", "second", "third"]);
		samplers("0 1 2", "uniform  sampler2D\tfirst ;uniform\nsampler2D second; uniform vec4 color; uniform sampler2D third;", ["first", "second", "third"]);
		// What is in a comment is not declared
		samplers("0 1", "// uniform sampler2D old;\n/* uniform sampler2D older;\nuniform sampler2D oldest; */ uniform sampler2D first; uniform sampler2D second;",
			["first", "second"]);
		samplers("0 1", "uniform /* the first */ sampler2D first; uniform sampler2D /* one */ second /* more */;", ["first", "second"]);
		// OpenGL has the precision only in its versions for devices, and a name that is declared twice is one sampler
		samplers("0 1 2",
			"#ifdef GL_ES\nuniform lowp sampler2D first; uniform mediump sampler2D second; uniform highp sampler2D third;\n#else\nuniform sampler2D first; uniform sampler2D second; uniform sampler2D third;\n#endif\n",
			["first", "second", "third"]);
	}

	public function test_vertexSampler()
	{
		// Those of the vertex program come first, and one of both programs is one sampler
		var vertex = "attribute vec2 position; uniform sampler2D both; varying float red;
			void main(void) { red = texture2D(both, vec2(0.5)).r; gl_Position = vec4(position, 0.0, 1.0); }";
		var fragment = "uniform sampler2D ground; uniform sampler2D both; varying float red;
			void main(void) { gl_FragColor = vec4(texture2D(ground, vec2(0.5)).r, texture2D(both, vec2(0.5)).r, red, 1.0); }";
		Assert.equals("both ground", Program3D.__getSamplerNames(vertex, fragment).join(" "));
		if (skip()) return;

		var gl = context.gl;

		if (gl.getParameter(gl.MAX_VERTEX_TEXTURE_IMAGE_UNITS) == 0)
		{
			Assert.pass();
			return;
		}

		setTextures(2);
		context.setProgram(makeProgram(vertex, fragment));
		Assert.equals("1 0 0", draw());
	}

	public function test_cube()
	{
		if (skip()) return;

		var fragment = "uniform samplerCube sky; uniform sampler2D ground; uniform samplerCube u_tex2;
			void main(void) { gl_FragColor = vec4(textureCube(sky, vec3(1.0, 0.0, 0.0)).r, texture2D(ground, vec2(0.5)).r,
			textureCube(u_tex2, vec3(0.0, -1.0, 0.0)).r, 1.0); }";
		setTextures(3);

		for (i in [0, 2])
		{
			var texture = context.createCubeTexture(4, BGRA, false);
			for (side in 0...6) texture.uploadFromBitmapData(new BitmapData(4, 4, false, getColor(i)), side);
			textures[i].dispose();
			textures[i] = texture;
			context.setTextureAt(i, texture);
		}

		context.setProgram(makeProgram(VERTEX, fragment));
		Assert.equals("0 1 2", draw());
	}

	public function test_otherTextures()
	{
		if (skip()) return;

		// The textures of a program that is there already may change, and be none
		setTextures(3);
		context.setProgram(makeProgram(VERTEX, getFragment("uniform sampler2D first; uniform sampler2D last;", ["first", "last"])));
		Assert.equals("0 1", draw(2));
		context.setTextureAt(0, textures[1]);
		context.setTextureAt(1, textures[2]);
		Assert.equals("1 2", draw(2));
		context.setTextureAt(0, null);
		Assert.equals("none 2", draw(2));
	}

	public function test_samplerState()
	{
		if (skip()) return;

		// A sampler's state goes to the texture that it reads
		var bitmapData = new BitmapData(2, 1, false, 0);
		bitmapData.setPixel32(1, 0, 0xFFFF0000);
		textures = [
			for (i in 0...2)
			{
				var texture = context.createRectangleTexture(2, 1, BGRA, false);
				texture.uploadFromBitmapData(bitmapData);
				context.setTextureAt(i, texture);
				texture;
			}
		];
		context.setSamplerStateAt(0, CLAMP, NEAREST, MIPNONE);
		context.setSamplerStateAt(1, CLAMP, LINEAR, MIPNONE);
		context.setProgram(makeProgram(VERTEX,
			"uniform sampler2D sharp; uniform sampler2D smooth_;
			void main(void) { gl_FragColor = vec4(texture2D(sharp, vec2(0.45, 0.5)).r, texture2D(smooth_, vec2(0.45, 0.5)).r, 0.0, 1.0); }"));
		var pixel = readPixel();
		context.setSamplerStateAt(1, CLAMP, NEAREST, MIPNONE);
		Assert.equals(0, pixel[0]);
		Assert.isTrue(pixel[1] > 80 && pixel[1] < 130, "not between the two pixels: " + pixel[1]);
	}

	public function test_currentProgram()
	{
		if (skip()) return;

		// The program that is set stays the one that draws, while another gets its sources
		setTextures(3);
		var declared = "uniform sampler2D u_tex0; uniform sampler2D u_tex1; uniform sampler2D u_tex2;";
		var first = makeProgram(VERTEX, getFragment(declared, ["u_tex0", "u_tex1"]));
		context.setProgram(first);
		Assert.equals("0 1", draw(2));
		var second = makeProgram(VERTEX, getFragment(declared, ["u_tex2", "u_tex0"]));
		Assert.equals("0 1", draw(2));
		context.setProgram(second);
		Assert.equals("2 0", draw(2));
		context.setProgram(first);
		Assert.equals("0 1", draw(2));

		// It may get other sources itself
		first.uploadSources(VERTEX, getFragment("uniform sampler2D last; uniform sampler2D u_tex0;", ["u_tex0", "last"]));
		Assert.equals("0 1", draw(2));
		first.uploadSources(VERTEX, getFragment("uniform sampler2D u_tex2; uniform sampler2D left;", ["u_tex2", "left"]));
		Assert.equals("2 0", draw(2));
	}

	public function test_noCurrentProgram()
	{
		if (skip()) return;

		setTextures(2);
		context.setProgram(null);
		context.__flushGLProgram();
		var program = makeProgram(VERTEX, getFragment("uniform sampler2D first; uniform sampler2D last;", ["first", "last"]));
		context.setProgram(program);
		Assert.equals("0 1", draw(2));
	}

	public function test_agalProgram()
	{
		if (skip()) return;

		// A program of AGAL has its own samplers, before and after one of GLSL gets its sources
		setTextures(3);
		var assembler = new AGALMiniAssembler();
		var vertex = assembler.assemble("vertex", "mov op, va0\nmov v0, vc0");
		var fragment = assembler.assemble("fragment",
			"tex ft0, v0, fs0 <2d,nearest,nomip>\ntex ft1, v0, fs2 <2d,nearest,nomip>\nmov ft2, fc0\nmov ft2.x, ft0.x\nmov ft2.y, ft1.x\nmov oc, ft2");
		var agal = context.createProgram();
		agal.upload(vertex, fragment);
		context.setProgram(agal);
		context.setProgramConstantsFromVector(VERTEX, 0, new Vector([0.5, 0.5, 0, 1]));
		context.setProgramConstantsFromVector(FRAGMENT, 0, new Vector([0.0, 0, 0, 1]));
		Assert.equals("0 2", draw(2));
		var glsl = makeProgram(VERTEX, getFragment("uniform sampler2D first; uniform sampler2D last;", ["last", "first"]));
		Assert.equals("0 2", draw(2));
		context.setProgram(glsl);
		Assert.equals("1 0", draw(2));
		context.setProgram(agal);
		Assert.equals("0 2", draw(2));
	}

	public function test_indices()
	{
		if (skip()) return;

		// Attributes and uniforms are found by their names, and a sampler is no constant
		setTextures(2);
		var program = makeProgram("attribute vec2 position; uniform mat4 matrix; void main(void) { gl_Position = matrix * vec4(position, 0.0, 1.0); }",
			"uniform sampler2D first; uniform sampler2D u_tex0; uniform mat4 colors;
			void main(void) { gl_FragColor = vec4(texture2D(first, vec2(0.5)).r, texture2D(u_tex0, vec2(0.5)).r, colors[0].x, 1.0); }");
		Assert.equals(0, program.getAttributeIndex("position"));
		Assert.equals(-1, program.getAttributeIndex("matrix"));
		Assert.equals(-1, program.getConstantIndex("first"));
		Assert.equals(-1, program.getConstantIndex("u_tex0"));
		Assert.equals(-1, program.getConstantIndex("position"));

		context.setProgram(program);
		context.setProgramConstantsFromMatrix(VERTEX, program.getConstantIndex("matrix"), new Matrix3D());
		context.setProgramConstantsFromMatrix(FRAGMENT, program.getConstantIndex("colors"),
			new Matrix3D(new Vector([0x5A / 0xFF, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1])));
		Assert.equals("1 0 5", draw());
	}

	public function test_ownUniforms()
	{
		if (skip()) return;

		// Who sets the uniforms of the samplers with OpenGL keeps what was set
		setTextures(3);
		var program = makeProgram(VERTEX, getFragment("uniform sampler2D first; uniform sampler2D last;", ["first", "last"]));
		var other = makeProgram(VERTEX, getFragment("uniform sampler2D u_tex1;", ["u_tex1"]));
		context.setProgram(program);
		Assert.equals("0 1", draw(2));
		var gl = context.gl;
		gl.uniform1i(gl.getUniformLocation(program.__glProgram, "first"), 2);
		Assert.equals("2 1", draw(2));
		context.setProgram(other);
		Assert.equals("0", draw(1));
		context.setProgram(program);
		Assert.equals("2 1", draw(2));
	}

	// Checks which textures the samplers read, by the names of those that are used
	private function samplers(expected:String, declarations:String, used:Array<String>, ?pos:haxe.PosInfos):Void
	{
		var names = Program3D.__getSamplerNames(VERTEX, declarations);
		Assert.equals(expected, [for (name in used) Std.string(names.indexOf(name))].join(" "), pos);
		if (context == null) return;

		setTextures(16);
		var program = makeProgram(VERTEX, getFragment(declarations, used));
		context.setProgram(program);
		Assert.equals(expected, draw(used.length), pos);
		context.setProgram(null);
		program.dispose();
	}

	private function skip():Bool
	{
		if (context != null) return false;
		Assert.pass();
		return true;
	}

	private function makeProgram(vertex:String, fragment:String):Program3D
	{
		var program = context.createProgram(GLSL);
		program.uploadSources(vertex, fragment);
		return program;
	}

	// The red, green and blue of what the program draws are the red of its samplers' textures
	private static function getFragment(declarations:String, used:Array<String>):String
	{
		var values = [for (i in 0...3) i < used.length ? 'texture2D(${used[i]}, vec2(0.5)).r' : "0.0"];
		return declarations + " void main(void) { gl_FragColor = vec4(" + values.join(", ") + ", 1.0); }";
	}

	private static function getColor(texture:Int):Int
	{
		return (texture + 1) * 0x0F0000;
	}

	// Sets as many textures, each of another color
	private function setTextures(length:Int):Void
	{
		for (i in textures.length...length)
		{
			var texture = context.createRectangleTexture(4, 4, BGRA, false);
			texture.uploadFromBitmapData(new BitmapData(4, 4, false, getColor(i)));
			textures.push(texture);
			context.setTextureAt(i, texture);
		}
	}

	private function readPixel():UInt8Array
	{
		context.setRenderToTexture(target);
		context.clear(0, 0, 0, 1);
		context.setBlendFactors(ONE, ZERO);
		context.setColorMask(true, true, true, true);
		context.setCulling(NONE);
		context.setDepthTest(false, ALWAYS);
		context.setStencilActions();
		context.setScissorRectangle(null);
		context.setVertexBufferAt(0, vertices, 0, FLOAT_2);
		context.drawTriangles(indices);

		var pixel = new UInt8Array(4);
		var gl = context.gl;
		gl.readPixels(1, 1, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, pixel);
		return pixel;
	}

	// Draws, and says which texture each of the program's samplers read
	private function draw(length:Int = 3):String
	{
		var pixel = readPixel();
		return [for (i in 0...length) pixel[i] == 0 ? "none" : Std.string(pixel[i] / 0x0F - 1)].join(" ");
	}
	#else
	@Ignored
	public function test_sources() {}
	#end
}
