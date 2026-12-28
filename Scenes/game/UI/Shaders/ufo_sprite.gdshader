shader_type canvas_item;

// Textura del contorno y trazos interiores (misma medida que la del color plano)
uniform sampler2D contorno : filter_nearest;

varying float valor;
varying float flash;
varying float fade;
varying float usa_color_fijo;
varying vec3 color_instancia;

void vertex() {
	valor = INSTANCE_CUSTOM.r * 100.0;   // porcentaje de daño
	flash = INSTANCE_CUSTOM.g;
	fade = INSTANCE_CUSTOM.b;
	usa_color_fijo = INSTANCE_CUSTOM.a;  // 1.0 = no es "normal"
	color_instancia = COLOR.rgb;         // acá llega el color de la instancia
}

void fragment() {
	vec3 azul     = vec3(0.20, 0.68, 0.96); // azul cielo vibrante
	vec3 verde    = vec3(0.22, 0.72, 0.25); // verde intenso
	vec3 amarillo = vec3(0.96, 0.80, 0.15); // amarillo dorado fuerte
	vec3 rojo     = vec3(0.88, 0.18, 0.18); // rojo vivo

	vec3 color;
	if (usa_color_fijo > 0.5) {
		color = color_instancia;
	} else if (valor <= 25.0) {
		color = mix(azul, verde, valor / 25.0);
	} else if (valor <= 50.0) {
		color = mix(verde, amarillo, (valor - 25.0) / 25.0);
	} else {
		color = mix(amarillo, rojo, (valor - 50.0) / 50.0);
	}
	color = mix(color, vec3(1.0), flash);

	// Se pone el contorno encima del color plano, en el mismo dibujo
	vec4 linea = texture(contorno, UV);

	// Sin vida (daño al 100%), el contorno desaparece
	if (valor >= 99.99) {
		linea.a = 0.0;
	}

	float relleno_a = COLOR.a * (1.0 - linea.a);
	float alfa = linea.a + relleno_a;
	vec3 final_rgb = (linea.rgb * linea.a + color * relleno_a) / max(alfa, 0.001);

	COLOR = vec4(final_rgb, alfa * (1.0 - fade));
}