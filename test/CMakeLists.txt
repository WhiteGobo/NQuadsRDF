include(CTest)

add_executable(NQuadsRDF_testa
	testa.c
)
target_link_libraries(NQuadsRDF_testa
	NQuadsRDF
)


set(testsuffix "NQuadsRDF::")

foreach(x IN ITEMS "00" "01" "02" "03" "04" "05" "06" "07" "08")
	set(testname "${testsuffix}test${x}")
	add_test(NAME "${testname}" COMMAND NQuadsRDF_testa
		ARGS
		"--input" "${CMAKE_CURRENT_SOURCE_DIR}/input${x}.nq"
	)
	set_property(TEST ${testname} PROPERTY LABELS "NQuadsRDF")
endforeach()
