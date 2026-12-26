#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include <espeak-ng/speak_lib.h>

extern int option_phoneme_input;

static char *result = NULL;
static size_t result_capacity = 0;
static char *trace = NULL;
static size_t trace_length = 0;

static int discard_audio(short *wav, int samples, espeak_EVENT *events)
{
	return 0;
}

static void append(const char *text, size_t *length)
{
	size_t extra = strlen(text);
	if (*length + extra + 2 > result_capacity) {
		result_capacity = (*length + extra + 2) * 2;
		result = realloc(result, result_capacity);
	}
	if (*length > 0)
		result[(*length)++] = ' ';
	memcpy(result + *length, text, extra);
	*length += extra;
	result[*length] = '\0';
}

int war2aty_init(const char *data_path)
{
	if (espeak_Initialize(AUDIO_OUTPUT_SYNCHRONOUS, 0, data_path, espeakINITIALIZE_DONT_EXIT) < 0)
		return -1;
	option_phoneme_input = 1;
	espeak_SetSynthCallback(discard_audio);
	return espeak_SetVoiceByName("arz") == EE_OK ? 0 : -2;
}

const char *war2aty_phonemize(const char *text)
{
	size_t length = 0;
	const void *cursor = text;
	if (result_capacity == 0) {
		result_capacity = 256;
		result = malloc(result_capacity);
	}
	result[0] = '\0';
	while (cursor != NULL) {
		const char *phonemes = espeak_TextToPhonemes(&cursor, espeakCHARS_UTF8, espeakPHONEMES_IPA);
		if (phonemes != NULL && phonemes[0] != '\0')
			append(phonemes, &length);
	}
	return result;
}

const char *war2aty_phonemize_trace(const char *text)
{
	FILE *stream = open_memstream(&trace, &trace_length);
	if (stream == NULL)
		return "";
	espeak_SetPhonemeTrace(espeakPHONEMES_SHOW | espeakPHONEMES_IPA, stream);
	espeak_Synth(text, strlen(text) + 1, 0, POS_CHARACTER, 0, espeakCHARS_AUTO | espeakPHONEMES | espeakENDPAUSE, NULL, NULL);
	espeak_Synchronize();
	espeak_SetPhonemeTrace(0, NULL);
	fclose(stream);
	return trace;
}
