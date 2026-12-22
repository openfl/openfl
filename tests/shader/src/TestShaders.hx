package;

import openfl.display.Shader;
import openfl.utils.ByteArray;

/**
	The same small shaders for OpenFL, in GLSL, and for AIR, as Pixel Bender byte code, so that the tests can
	expect of OpenFL what AIR 32 draws.
**/
class TestShaders
{
	/**
		Makes one of these shaders:

		- `back`, `front`: the first and the second of their inputs `back` and `front`
		- `mix`: half of `back` and half of `front`
		- `constant`, `constant2`: the parameter `color`, without inputs and with `back` and `front`
		- `coord`, `coord2`: the position in pixels / 64 in red and green, without inputs and with `back` and `front`
		- `src`: its input `src`
		- `three`: the last of its inputs `back`, `front` and `extra`
		- `types`, not for AIR: 1 in red if the parameter `flag` is true, and `number` / 255 in green
		- `bitmap`, `openfl_Texture`, not for AIR: green, with an input of that name
	**/
	public static function make(name:String):Shader
	{
		#if flash
		var hex:String = Reflect.field(BYTE_CODE, name);
		var bytes = new ByteArray();
		for (i in 0...hex.length >> 1)
		{
			bytes.writeByte(Std.parseInt("0x" + hex.substr(i * 2, 2)));
		}
		bytes.position = 0;
		return new Shader(bytes);
		#else
		var shader = new Shader();
		shader.glVertexSource = "attribute vec4 openfl_Position;
			attribute vec2 openfl_TextureCoord;
			uniform mat4 openfl_Matrix;
			varying vec2 openfl_TextureCoordv;
			void main(void) {
				openfl_TextureCoordv = openfl_TextureCoord;
				gl_Position = openfl_Matrix * openfl_Position;
			}";
		var both = "uniform sampler2D back;
			uniform sampler2D front;
			";
		var body = switch (name)
		{
			case "back": both + "void main(void) { gl_FragColor = texture2D(back, openfl_TextureCoordv); }";
			case "front": both + "void main(void) { gl_FragColor = texture2D(front, openfl_TextureCoordv); }";
			case "mix": both
				+ "void main(void) { gl_FragColor = 0.5 * (texture2D(back, openfl_TextureCoordv) + texture2D(front, openfl_TextureCoordv)); }";
			case "constant": "uniform vec4 color;
				void main(void) { gl_FragColor = color; }";
			case "constant2": both + "uniform vec4 color;
				void main(void) { gl_FragColor = color; }";
			case "coord": "uniform vec2 openfl_TextureSize;
				void main(void) { gl_FragColor = vec4(openfl_TextureCoordv * openfl_TextureSize / 64.0, 0.0, 1.0); }";
			case "coord2": both + "uniform vec2 openfl_TextureSize;
				void main(void) { gl_FragColor = vec4(openfl_TextureCoordv * openfl_TextureSize / 64.0, 0.0, 1.0); }";
			case "src": "uniform sampler2D src;
				void main(void) { gl_FragColor = texture2D(src, openfl_TextureCoordv); }";
			case "three": both + "uniform sampler2D extra;
				void main(void) { gl_FragColor = texture2D(extra, openfl_TextureCoordv); }";
			case "types": "uniform bool flag;
				uniform int number;
				void main(void) { gl_FragColor = vec4(flag ? 1.0 : 0.0, float(number) / 255.0, 0.0, 1.0); }";
			case "bitmap", "openfl_Texture": "uniform sampler2D " + name + ";
				void main(void) { gl_FragColor = vec4(0.0, 1.0, texture2D(" + name + ", openfl_TextureCoordv).a * 0.001, 1.0); }";
			default: null;
		}
		shader.glFragmentSource = "varying vec2 openfl_TextureCoordv;
			" + body;
		return shader;
		#end
	}

	#if flash
	private static var BYTE_CODE = {
		back: "a501000000a404004261636ba00c6e616d657370616365006f70656e666c00a00c76656e646f72006f70656e666c00a00876657273696f6e000100a1010200000c5f4f7574436f6f726400a300046261636b00a3010466726f6e7400a1020401000f64737400300100f100001000",
		front: "a501000000a4050046726f6e74a00c6e616d657370616365006f70656e666c00a00c76656e646f72006f70656e666c00a00876657273696f6e000100a1010200000c5f4f7574436f6f726400a300046261636b00a3010466726f6e7400a1020401000f64737400300100f100001001",
		mix: "a501000000a403004d6978a00c6e616d657370616365006f70656e666c00a00c76656e646f72006f70656e666c00a00876657273696f6e000100a1010200000c5f4f7574436f6f726400a300046261636b00a3010466726f6e7400a1020401000f64737400300100f100001000300200f100001001320300803f000000010100f302001b00030100f303000000",
		constant: "a501000000a40800436f6e7374616e74a00c6e616d657370616365006f70656e666c00a00c76656e646f72006f70656e666c00a00876657273696f6e000100a1010200000c5f4f7574436f6f726400a1010402000f636f6c6f7200a1020401000f647374001d0100f302001b00",
		constant2: "a501000000a40900436f6e7374616e7432a00c6e616d657370616365006f70656e666c00a00c76656e646f72006f70656e666c00a00876657273696f6e000100a1010200000c5f4f7574436f6f726400a300046261636b00a3010466726f6e7400a1010402000f636f6c6f7200a1020401000f647374001d0100f302001b00",
		coord: "a501000000a40500436f6f7264a00c6e616d657370616365006f70656e666c00a00c76656e646f72006f70656e666c00a00876657273696f6e000100a1010200000c5f4f7574436f6f726400a1020401000f64737400320200803c8000001d0100c100001000030100c1020000003201002000000000320100103f800000",
		coord2: "a501000000a40600436f6f726432a00c6e616d657370616365006f70656e666c00a00c76656e646f72006f70656e666c00a00876657273696f6e000100a1010200000c5f4f7574436f6f726400a300046261636b00a3010466726f6e7400a1020401000f64737400320200803c8000001d0100c100001000030100c1020000003201002000000000320100103f800000",
		src: "a501000000a40300537263a00c6e616d657370616365006f70656e666c00a00c76656e646f72006f70656e666c00a00876657273696f6e000100a1010200000c5f4f7574436f6f726400a3000473726300a1020401000f64737400300100f100001000",
		three: "a501000000a405005468726565a00c6e616d657370616365006f70656e666c00a00c76656e646f72006f70656e666c00a00876657273696f6e000100a1010200000c5f4f7574436f6f726400a300046261636b00a3010466726f6e7400a30204657874726100a1020401000f64737400300100f100001002"
	};
	#end
}
