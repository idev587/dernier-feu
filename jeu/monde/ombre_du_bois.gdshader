shader_type spatial;
#include "res://monde/vent.gdshaderinc"
// L'ombre des troncs et des branches un peu éloignés : une forme simple, rentrée de quelques centimètres
// pour que le vrai tronc, plus détaillé, ne se retrouve jamais dans sa propre ombre.
instance uniform float graine : instance_index(6) = 0.0;

void vertex() {
	VERTEX += vent_dans_l_arbre(VERTEX, MODEL_MATRIX, graine, TIME) - NORMAL * 0.045;
}
