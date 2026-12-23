# পুরান ঢাকার ৪০০ নম্বর গলি — Godot 4.8 Native 3D Edition

## কেন Godot 3.6-এর বদলে Godot 4.8 (OpenGL 3 Compatibility)?
- **Godot 3.6 LTS**-এ বিল্ট-ইন **HarfBuzz Bengali text shaping** না থাকায় বাংলা যুক্তাক্ষর ভেঙে যায় (`পুরান`, `বুড়িগঙ্গা`, `ক্লু-বোর্ড`)।
- **Godot 4.8-stable (`gl_compatibility` / OpenGL 3.3)** তোমার পিসিতে (**Windows 10 Build 18363 / 1909**, `3.8 GB RAM`, `Intel UHD 605`) কোনো ইনস্টলার ছাড়াই পোর্টেবল হিসেবে চলেছে এবং **HarfBuzz বাংলা শেপিং** দিয়ে সব বাংলা ফন্ট একদম নিখুঁত দেখায়!

## কীভাবে চালাবে (১ ক্লিকে!)
- **গেম খেলতে:** [PLAY_GODOT.bat](PLAY_GODOT.bat) ডাবল-ক্লিক করো।
- **ভিজ্যুয়াল 3D এডিটরে খুলতে:** [OPEN_GODOT_EDITOR.bat](OPEN_GODOT_EDITOR.bat) ডাবল-ক্লিক করো।

## কী কী পোর্ট করা হয়েছে (১০০% ফ্রি, MIT লাইসেন্স)
- **৪৯টি বাংলা ভয়েস MP3** (`assets/audio/*.mp3`)
- **১৩টি পোর্ট্রেট ও প্রমাণ JPG** (`assets/portraits/*.jpg`)
- **৪টি GLB 3D ক্যারেক্টার** (`ali.glb`, `neela.glb`, `jabbar.glb`, `sohel.glb`)
- **৩টি Hind Siliguri বাংলা TTF ফন্ট** (`assets/fonts/`)
- **৪-লেন ঢাকার রাস্তা, ১০টি জোন, উন্নত বুড়িগঙ্গা ঘাট (কাঠের জেটি, পানির ঢেউ, বাঁশের লণ্ঠন-খুঁটি ও নৌকা)**
- **লুপ ১–৫, ২৪টি ক্লু, ১২টি আইটেম, ৭টি ডিডাকশন, ৩টি পাজল, QTE, ৪৫s টিজার, True Ending 3D সূর্যোদয় ও ৬টি এন্ডিং (লকড শর্ত দেখানো বাটনসহ!)**
