"""Studio: merge the saved LoRA adapter into 16-bit weights (runs/<tag>/merged), no note text involved."""
import os, sys
os.environ.setdefault("UNSLOTH_RETURN_LOGITS", "0")
from unsloth import FastModel
run = os.path.join(os.path.expanduser("~"), "distill", "runs", sys.argv[1])
model, tok = FastModel.from_pretrained(os.path.join(run, "adapter"), max_seq_length=4096, load_in_4bit=False)
model.save_pretrained_merged(os.path.join(run, "merged"), tok, save_method="merged_16bit")
print("MERGED")
