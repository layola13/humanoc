# humanbuild skill

Build parametric humans on Bob. Read `humanbuild.py spec` for parameters,
`doctor` for bob/asset status. A character archive is a parameter vector
(JSON), not a baked mesh: edit parameters, rebuild, check bob's report
(watertight/volume/bbox), render with photo() for a studio shot.
Body data is mpfb2 CC0; eye system follows humanoit-style algorithms
reimplemented plugin-side. Engine is stock bob; never patch bob for human.
