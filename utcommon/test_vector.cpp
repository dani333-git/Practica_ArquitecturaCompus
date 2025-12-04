#include <gtest/gtest.h>

#include "vector.hpp"

TEST(test_vector, magnitude_zero) {
    render::vector vec{0.0, 0.0, 0.0};
    EXPECT_EQ(vec.magnitude(), 0.0);
}

TEST(test_vector, magnitude_positive) {
    render::vector vec{3.0, 4.0, 0.0};
    EXPECT_EQ(vec.magnitude(), 5.0);
}

TEST(test_vector, addition) {
    render::vector v1{1.0, 2.0, 3.0};
    render::vector v2{4.0, 5.0, 6.0};
    render::vector result = v1 + v2;
    EXPECT_DOUBLE_EQ(result.get_x(), 5.0);
    EXPECT_DOUBLE_EQ(result.get_y(), 7.0);
    EXPECT_DOUBLE_EQ(result.get_z(), 9.0);
}

TEST(test_vector, subtraction) {
    render::vector v1{5.0, 7.0, 9.0};
    render::vector v2{1.0, 2.0, 3.0};
    render::vector result = v1 - v2;
    EXPECT_DOUBLE_EQ(result.get_x(), 4.0);
    EXPECT_DOUBLE_EQ(result.get_y(), 5.0);
    EXPECT_DOUBLE_EQ(result.get_z(), 6.0);
}

TEST(test_vector, scalar_multiplication) {
    render::vector v{1.0, 2.0, 3.0};
    render::vector result = v * 2.0;
    EXPECT_DOUBLE_EQ(result.get_x(), 2.0);
    EXPECT_DOUBLE_EQ(result.get_y(), 4.0);
    EXPECT_DOUBLE_EQ(result.get_z(), 6.0);
}

TEST(test_vector, scalar_division) {
    render::vector v{2.0, 4.0, 6.0};
    render::vector result = v / 2.0;
    EXPECT_DOUBLE_EQ(result.get_x(), 1.0);
    EXPECT_DOUBLE_EQ(result.get_y(), 2.0);
    EXPECT_DOUBLE_EQ(result.get_z(), 3.0);
}

TEST(test_vector, dot_product) {
    render::vector v1{1.0, 2.0, 3.0};
    render::vector v2{4.0, 5.0, 6.0};
    double result = v1.dot(v2);
    EXPECT_DOUBLE_EQ(result, 32.0); // 1*4 + 2*5 + 3*6 = 32
}

TEST(test_vector, cross_product) {
    render::vector v1{1.0, 0.0, 0.0};
    render::vector v2{0.0, 1.0, 0.0};
    render::vector result = v1.cross(v2);
    EXPECT_DOUBLE_EQ(result.get_x(), 0.0);
    EXPECT_DOUBLE_EQ(result.get_y(), 0.0);
    EXPECT_DOUBLE_EQ(result.get_z(), 1.0);
}

TEST(test_vector, normalized) {
    render::vector v{3.0, 4.0, 0.0};
    render::vector result = v.normalized();
    EXPECT_DOUBLE_EQ(result.get_x(), 0.6);
    EXPECT_DOUBLE_EQ(result.get_y(), 0.8);
    EXPECT_DOUBLE_EQ(result.get_z(), 0.0);
    EXPECT_DOUBLE_EQ(result.magnitude(), 1.0);
}

TEST(test_vector, negation) {
    render::vector v{1.0, -2.0, 3.0};
    render::vector result = -v;
    EXPECT_DOUBLE_EQ(result.get_x(), -1.0);
    EXPECT_DOUBLE_EQ(result.get_y(), 2.0);
    EXPECT_DOUBLE_EQ(result.get_z(), -3.0);
}